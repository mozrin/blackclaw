"""Stage the SDK and export a Blackclaw app preset with Godot 4.7.2."""

import argparse
import shutil
import subprocess
from pathlib import Path

from prepare import APP, LANDSCAPE_PATH, WEB_LANDSCAPE_DIRECTORY, prepare


TARGETS = {
    "web": ("Web", "web/index.html"),
    "android": ("Android", "android/blackclaw.apk"),
    "linux": ("Linux", "linux/blackclaw.x86_64"),
    "windows": ("Windows", "windows/blackclaw.exe"),
    "macos": ("macOS", "macos/Blackclaw.zip"),
    "ios": ("iOS", "ios/Blackclaw.zip"),
}


def run_godot(*command: str) -> None:
    """Treat editor import diagnostics as failures as well as exit status."""
    result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False)
    print(result.stdout, end="", flush=True)
    if result.returncode != 0 or any(marker in result.stdout for marker in ("SCRIPT ERROR:", "\nERROR:")):
        raise SystemExit("Godot reported an import or export failure.")


def main() -> None:
    """Export selected targets into distinct directories."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("targets", nargs="+", choices=TARGETS)
    parser.add_argument("--debug", action="store_true")
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--project", type=Path, default=APP)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    project = args.project.resolve()
    output = (args.output or (project / "dist")).resolve()
    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    if not version.startswith("4.7.2.stable."):
        raise SystemExit(f"Use Godot 4.7.2 stable and matching export templates. Received {version}.")
    prepare(project)
    godot = [args.godot, "--headless", "--path", str(project)]
    run_godot(*godot, "--editor", "--import")
    for target in args.targets:
        preset, relative_path = TARGETS[target]
        artifact = output / relative_path
        artifact.parent.mkdir(parents=True, exist_ok=True)
        mode = "--export-debug" if args.debug or target == "android" else "--export-release"
        run_godot(*godot, mode, preset, str(artifact))
        if not artifact.is_file() or not artifact.stat().st_size:
            raise SystemExit(f"Godot did not produce {artifact}")
        if target == "web":
            shutil.copytree(
                project / LANDSCAPE_PATH,
                artifact.parent / WEB_LANDSCAPE_DIRECTORY,
                dirs_exist_ok=True,
                ignore=shutil.ignore_patterns("*.import"),
            )
        print(artifact, flush=True)


if __name__ == "__main__":
    main()
