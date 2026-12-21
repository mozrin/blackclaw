"""Stage Blackclaw's generated GDScript addon for the Godot application."""

import argparse
import shutil
from pathlib import Path


APP = Path(__file__).resolve().parents[1]
SOURCE = APP.parent / "packages/gdscript/addons/blackclaw_census"


def prepare(project: Path) -> None:
    """Copy the SDK into the project root without modifying its source package."""
    destination = project / "addons/blackclaw_census"
    if not (SOURCE / "census_routes.gd").is_file():
        raise SystemExit("The generated GDScript package is missing. Run openapi/generate.py first.")
    if not (project / "project.godot").is_file():
        raise SystemExit(f"Missing Godot project at {project}")
    shutil.copytree(SOURCE, destination, dirs_exist_ok=True)
    shutil.copy2(APP.parent / "assets/logo.png", destination / "blackclaw_logo.png")
    print(destination)


def main() -> None:
    """Default to the checked-out app and accept a separate build checkout."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=APP)
    prepare(parser.parse_args().project)


if __name__ == "__main__":
    main()
