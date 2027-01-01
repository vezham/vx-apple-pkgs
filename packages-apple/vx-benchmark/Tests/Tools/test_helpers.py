"""Exercise the packaged runner using an unrelated app without starting simulators or CI."""
import datetime as dt
from pathlib import Path
import plistlib
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from apple_suite import daytona_available, daytona_execute
from vxbenchmark import launch_samples, simulator_measurement


class ToolTests(unittest.TestCase):
    def test_uses_verified_product_and_manifest(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            products = root / "Build/Products"
            app = products / "Debug-iphonesimulator/Notes.app"
            app.mkdir(parents=True)
            (app / "Info.plist").write_bytes(plistlib.dumps({"CFBundleShortVersionString": "1.2.3"}))
            manifest = products / "Notes.xctestrun"
            manifest.touch()
            run = Mock(side_effect=["27.2", "", "notes.ready=10\nnotes.ready=12\n"])
            measure = simulator_measurement(
                run, root=root, project="Notes.xcodeproj", scheme="NotesQA", product="Notes",
                test="NotesTests/Startup", version="1.2.3", derived=root,
                build_settings=lambda sdk: ["CLOUD_ID="] if sdk >= (27, 0) else [],
                samples=lambda value: launch_samples(value, marker="notes.ready=", count=2))
            self.assertEqual(measure("QA")["summary"]["launch_ms"]["median"], 11)
            self.assertIn("CLOUD_ID=", run.call_args_list[1].args[0])
            self.assertIn(str(manifest), run.call_args_list[2].args[0])
            with self.assertRaises(ValueError):
                simulator_measurement(Mock(side_effect=["27.2", ""]), root=root, project="Notes.xcodeproj",
                                      scheme="NotesQA", product="Notes", test="NotesTests/Startup",
                                      version="1.2.4", derived=root, samples=str)

    def test_reservation_is_app_scoped_and_credentials_stay_on_runner(self):
        now = dt.datetime.now(dt.timezone.utc)
        env = dict(GITHUB_REPOSITORY="org/notes", GITHUB_REF="refs/heads/main", VX_SUITE="qa",
                   NOTES_DAYTONA_TOOLBOX="https://proxy.example.daytona.app/toolbox/sbx_qa",
                   NOTES_DAYTONA_UNTIL=(now + dt.timedelta(hours=1)).isoformat(),
                   NOTES_DAYTONA_EXEC="fake", PRIVATE_VALUE="never")
        budgets = {"qa": 12}
        kwargs = dict(repository="org/notes", ref="refs/heads/main", prefix="NOTES", minutes=budgets)
        self.assertTrue(daytona_available(env, now, **kwargs))
        self.assertFalse(daytona_available(dict(env, GITHUB_REF="refs/heads/other"), now, **kwargs))
        self.assertFalse(daytona_available(env, now + dt.timedelta(minutes=50), **kwargs))
        call = Mock(side_effect=[{"id": "mock"}, {"frames": [], "eof": True}, {"exitCode": 0}])
        self.assertEqual(daytona_execute(env, call, name="notes", script="true", minutes=budgets,
                                         marker="NOTES_REPORT"), {})
        guest = call.call_args_list[0].args[1]["env"]
        self.assertNotIn("NOTES_DAYTONA_EXEC", guest)
        self.assertNotIn("PRIVATE_VALUE", guest)
