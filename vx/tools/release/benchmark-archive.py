"""Pack the portable Python drivers for the shared Apple release."""
from pathlib import Path
import sys
from zipfile import ZipFile, ZipInfo

TOOLS = Path(__file__).resolve().parents[3] / "packages-apple/vx-benchmark/tools"
FILES = ("apple_baseline.py", "apple_suite.py", "vxbenchmark.py")


def pack(destination):
    archive = destination / "benchmark-tools.zip"
    with ZipFile(archive, "w") as output:
        for name in FILES:
            source = (TOOLS / name).read_bytes()
            compile(source, name, "exec")
            # Fixed timestamps and stored bytes give identical digests across releases.
            output.writestr(ZipInfo(name), source)
    with ZipFile(archive) as result:
        if result.testzip() or result.namelist() != list(FILES):
            raise ValueError("Invalid benchmark archive")


if __name__ == "__main__":
    pack(Path(sys.argv[1]))
