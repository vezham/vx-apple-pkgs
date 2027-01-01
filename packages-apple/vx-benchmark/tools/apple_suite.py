"""Plan trusted Apple benchmark jobs and check paired reports before release."""
import argparse
import base64
import datetime as dt
import gzip
import json
import os
from pathlib import Path
import re
import time
from urllib import error, parse, request


def plan(config, suite, version, expected="", *, scheduled=False, intel=True):
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version) or (expected and version != expected):
        raise ValueError("Candidate version does not match the requested release")
    if (expected or scheduled) and suite != "full":
        raise ValueError("Scheduled and versioned runs require the full suite")
    names = config["full"] if suite == "full" else [suite]
    if not isinstance(names, list) or not names or len(set(names)) != len(names):
        raise ValueError("Expected a nonempty list of distinct benchmark suites")
    jobs = []
    for name in names:
        if not re.fullmatch(r"[a-z][a-z0-9-]*", name) or name not in config["suites"]:
            raise ValueError(f"Unknown benchmark suite {name}")
        job = config["suites"][name]
        runner = job["runner"]
        if suite != "full" and not intel:
            runner = job.get("alternate", runner)
        if not re.fullmatch(r"(?:macos|xcode)-[0-9]+(?:-intel)?", runner):
            raise ValueError("Expected a standard hosted Apple runner")
        count = job["cases"]
        timeout = job.get("minutes", 120)
        if type(count) is not int or count < 1 or type(timeout) is not int or not 1 <= timeout <= 360:
            raise ValueError("Invalid case count or timeout")
        jobs.append(dict(suite=name, runner=runner, cases=count, minutes=timeout))
    return {"include": jobs}


def check_report(report, *, suite, count, version, sha, baseline, baseline_sha):
    required = dict(suite=suite, version=version, candidate_sha=sha,
                    baseline_version=baseline, baseline_sha=baseline_sha)
    for field, value in required.items():
        if not value or report.get(field) != value:
            raise ValueError(f"Benchmark report mismatch for {field}")
    if report["complete"] is not True or report["failures"] != {} or report["regressions"] != []:
        raise ValueError("Incomplete or failed benchmark report")
    cases, comparisons = report["cases"], report["comparisons"]
    if count < 1 or len(cases) != count or cases.keys() != comparisons.keys():
        raise ValueError("Missing cases or baseline comparisons")
    for name, comparison in comparisons.items():
        if comparison["confirmed"] != [] or not comparison["pairs"]:
            raise ValueError(f"Missing or regressed comparison for {name}")


class NoRedirect(request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def daytona_available(env, now, *, repository, ref, prefix, minutes):
    endpoint = env.get(prefix + "_DAYTONA_TOOLBOX", "")
    if not (env.get("GITHUB_REPOSITORY") == repository and
            env.get("GITHUB_REF") == ref and env.get(prefix + "_DAYTONA_EXEC") and
            re.fullmatch(r"https://proxy\.[a-z0-9.-]+\.daytona\.app/toolbox/sbx_[a-zA-Z0-9_-]+", endpoint)):
        return False
    try:
        end = dt.datetime.fromisoformat(env[prefix + "_DAYTONA_UNTIL"].replace("Z", "+00:00"))
        return end > now + dt.timedelta(minutes=minutes[env["VX_SUITE"]] + 5)
    except (KeyError, TypeError, ValueError):
        return False


def daytona_call(env, path, body=None, *, prefix):
    req = request.Request(env[prefix + "_DAYTONA_TOOLBOX"] + "/processes" + path,
                          headers={"Authorization": "Bearer " + env[prefix + "_DAYTONA_EXEC"],
                                   "Content-Type": "application/json"},
                          data=json.dumps(body).encode() if body else None)
    # Never replay a POST after losing the response.
    for attempt in range(4):
        try:
            with request.build_opener(NoRedirect()).open(req, timeout=30) as response:
                return json.load(response)
        except (error.URLError, TimeoutError, ConnectionError) as exc:
            if body or attempt == 3 or getattr(exc, "code", 500) in (401, 403, 404):
                raise
            time.sleep(2 ** attempt)


def daytona_execute(env, call, *, name, script, minutes, marker):
    """Run a pre-reserved macOS guest. The host supplies the trusted branch and reports to expect."""
    # Only these non-secret values may be passed to the guest. It fetches public code.
    keys = ("GITHUB_SHA", "VX_SUITE", "VX_BASE_SHA", "VX_VERSION", "VX_PREVIOUS",
            "VX_COLD", "VX_ENFORCE_BUDGETS")
    job = call("", {"kind": "exec", "name": name, "timeoutMs": minutes[env["VX_SUITE"]] * 60000,
                    "argv": ["/bin/bash", "-lc", script],
                    "env": {key: env.get(key, "") for key in keys}})
    path = "/" + parse.quote(job["id"], safe="")
    cursor = pending = ""
    reports = {}
    while True:
        page = call(path + "/logs?" + parse.urlencode({"cursor": cursor, "encoding": "text"}))
        if page.get("truncatedHead"):
            raise ValueError("Incomplete execution log")
        for frame in page["frames"] or []:
            pending += frame["data"]
            *lines, pending = pending.split("\n")
            for line in lines:
                if line.startswith(marker + " "):
                    _, report_name, payload = line.split(" ", 2)
                    if report_name in reports:
                        raise ValueError("Duplicate report")
                    reports[report_name] = json.loads(gzip.decompress(base64.b64decode(payload, validate=True)))
                else:
                    print("Mac | " + line[:400], flush=True)
        if page["eof"]:
            status = call(path)
            if status.get("exitCode") == 75:
                return None
            if status.get("exitCode") != 0:
                raise RuntimeError("Daytona build or tests failed: " + str(status.get("reason")))
            return reports
        cursor = page.get("nextCursor") or cursor
        time.sleep(8)


def print_comparison(report):
    if "comparisons" in report:
        print(f'Baseline {report["baseline_version"]} ({report["baseline_sha"]}) on this VM. Positive deltas mean slower or higher memory use.')
        print()
        print("| Case | First pair over tolerance | Pairs | Confirmed |")
        print("| --- | --- | ---: | --- |")
        for name, comparison in sorted(report["comparisons"].items()):
            pairs = comparison["pairs"]
            first = pairs[0]
            flagged = ", ".join(f"{metric} {first['loss_percent'][metric]}%" for metric in first["over_tolerance"])
            confirmed = ", ".join(comparison["confirmed"])
            print(f"| {name} | {flagged or '—'} | {len(pairs)} | {confirmed or '—'} |")
        print()
    if not report["complete"]:
        print("Incomplete run. See the job log and JSON artifact.")
    for case in report["failures"]:
        print(f"- Failed {case}")
    for regression in report.get("regressions", []):
        print(f"- Regression in {regression}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("operation", choices=["plan", "check"])
    env = os.environ
    if parser.parse_args().operation == "check":
        check_report(json.loads(Path(env["VX_REPORT"]).read_text()), suite=env["VX_SUITE"],
                     count=int(env["VX_CASES"]), version=env["VX_VERSION"], sha=env["GITHUB_SHA"],
                     baseline=env["VX_PREVIOUS"], baseline_sha=env["VX_BASE_SHA"])
        return
    config = json.loads((Path(env["VX_DRIVER"]) / "benchmark.json").read_text())
    settings = Path(config["version_file"]).read_text()
    versions = re.findall(r"(?m)^[ \t]*MARKETING_VERSION[ \t]*=[ \t]*([\d.]+)[ \t]*$", settings)
    if len(versions) != 1:
        raise ValueError("Expected one MARKETING_VERSION in the generated xcconfig")
    matrix = plan(config, env["VX_SUITE"], versions[0], env["VX_EXPECTED"],
                  scheduled=env["GITHUB_EVENT_NAME"] == "schedule", intel=env["VX_INTEL"] == "true")
    print(json.dumps(matrix))
    with open(env["GITHUB_OUTPUT"], "a") as output:
        print("matrix=" + json.dumps(matrix), file=output)
        print("version=" + versions[0], file=output)


if __name__ == "__main__":
    main()
