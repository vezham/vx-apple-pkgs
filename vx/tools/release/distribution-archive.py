"""Build the deterministic macOS distribution toolkit for the Nx release."""
from hashlib import sha256
from pathlib import Path
import sys
from zipfile import ZipFile, ZipInfo

TOOLS = Path(__file__).resolve().parents[1] / "release-apple"
FILES = (
    "build-dmg.sh", "check-mac.sh", "common.zsh", "dmg/dmg-background.tiff", "dmg/dmg.py",
    "generate-appcast.py", "install-mac.sh", "publish-mac.sh", "release-mac.sh",
)


def pack(destination):
    archive = destination / "distribution-tools.zip"
    with ZipFile(archive, "w") as output:
        for name in FILES:
            data = (TOOLS / name).read_bytes()
            if name.endswith(".py"):
                compile(data, name, "exec")
            info = ZipInfo(name)
            info.create_system = 3
            info.external_attr = (0o100755 if name.endswith(".sh") else 0o100644) << 16
            output.writestr(info, data)
    with ZipFile(archive) as result:
        if result.testzip() or tuple(result.namelist()) != FILES:
            raise ValueError("Invalid distribution archive")
    print(sha256(archive.read_bytes()).hexdigest())


if __name__ == "__main__":
    pack(Path(sys.argv[1]))
