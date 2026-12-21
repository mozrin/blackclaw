"""Stage the GDScript addon and self-contained Web export template."""

import argparse
import base64
import json
import re
import shutil
from pathlib import Path


APP = Path(__file__).resolve().parents[1]
SOURCE = APP.parent / "packages/gdscript/addons/blackclaw_census"
ARTWORK = {
    "EVERQUEST": "everquest-ii.webp",
    "PLANETSIDE": "planetside-2.webp",
    "DC_UNIVERSE": "dc-universe.webp",
    "MAGIC_ONLINE": "magic-online.webp",
    "LOGO": "logo.png",
}
STARTUP_MESSAGES = re.compile(r'^msgid "(STARTUP_[A-Z_]+)"\nmsgstr ("(?:\\.|[^"\\])*")$', re.M)


def prepare(project: Path) -> None:
    """Copy the SDK into the project root without modifying its source package."""
    destination = project / "addons/blackclaw_census"
    if not (SOURCE / "census_routes.gd").is_file():
        raise SystemExit("The generated GDScript package is missing. Run openapi/generate.py first.")
    if not (project / "project.godot").is_file():
        raise SystemExit(f"Missing Godot project at {project}")
    shutil.copytree(SOURCE, destination, dirs_exist_ok=True)
    shutil.copy2(APP.parent / "assets/logo.png", destination / "blackclaw_logo.png")
    write_web_shell(project, destination)
    print(destination)


def write_web_shell(project: Path, destination: Path) -> None:
    """Embed artwork so the preview can render before any engine assets arrive."""
    startup = project / "startup"
    shell = (startup / "web_shell.html").read_text(encoding="utf-8")
    for marker, filename in ARTWORK.items():
        image = base64.b64encode((startup / filename).read_bytes()).decode("ascii")
        image_format = Path(filename).suffix[1:]
        shell = shell.replace(f"@{marker}@", f"data:image/{image_format};base64,{image}")

    catalogs = {}
    for catalog in sorted((project / "i18n").glob("*.po")):
        language = catalog.stem.split("_", 1)[0]
        matches = STARTUP_MESSAGES.findall(catalog.read_text(encoding="utf-8"))
        catalogs[language.lower()] = {key: json.loads(value) for key, value in matches}
    english = catalogs["en"]
    messages = {language: {**english, **labels} for language, labels in catalogs.items()}
    serialized = json.dumps(messages).replace("<", r"\u003c")
    (destination / "startup_shell.html").write_text(
        shell.replace("@STARTUP_MESSAGES@", serialized), encoding="utf-8"
    )


def main() -> None:
    """Default to the checked-out app and accept a separate build checkout."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=APP)
    prepare(parser.parse_args().project)


if __name__ == "__main__":
    main()
