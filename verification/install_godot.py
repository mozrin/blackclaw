"""Get the pinned official Godot editor for the isolated Linux fixture build."""

import hashlib
import platform
import shutil
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.request import urlopen
from zipfile import ZipFile


VERSION = "4.7.2-stable"
RELEASE = f"https://github.com/godotengine/godot-builds/releases/download/{VERSION}"
ASSETS = {
    "x86_64": ("x86_64", "cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4"),
    "aarch64": ("arm64", "5dd0d86405cf7e8adf79fb6377b38ba682a2846cb378ffe5364f38c01ad29b9d"),
}


def install(destination: Path) -> None:
    """Copy the checksum-verified editor to the requested fixture path."""
    architecture = platform.machine()
    if architecture not in ASSETS:
        raise SystemExit(f"Godot fixture runner does not support Linux {architecture}")
    suffix, expected = ASSETS[architecture]
    binary = f"Godot_v{VERSION}_linux.{suffix}"
    with TemporaryDirectory() as directory:
        archive = Path(directory) / "godot.zip"
        with urlopen(f"{RELEASE}/{binary}.zip", timeout=60) as response, archive.open("wb") as stream:
            shutil.copyfileobj(response, stream)
        with archive.open("rb") as stream:
            if hashlib.file_digest(stream, "sha256").hexdigest() != expected:
                raise SystemExit("Godot release archive checksum mismatch")
        with ZipFile(archive) as release, release.open(binary) as source, destination.open("wb") as stream:
            shutil.copyfileobj(source, stream)
        destination.chmod(0o755)


if __name__ == "__main__":
    install(Path(sys.argv[1]))
