"""Generate contract-derived routes for the native and .NET read clients."""

import json
import re
import shutil
import subprocess
from pathlib import Path


OPERATIONS = {
    "discoverCollections": ("serviceId", "namespace"),
    "queryCollection": ("serviceId", "namespace", "collection"),
    "lookupRecord": ("serviceId", "namespace", "collection", "identifier"),
    "countCollection": ("serviceId", "namespace", "collection"),
    "discoverCollectionsXml": ("serviceId", "namespace"),
    "readCollectionXml": ("serviceId", "verb", "namespace", "collection"),
    "lookupRecordXml": ("serviceId", "namespace", "collection", "identifier"),
    "getImageFile": ("product", "imageDirectory", "filename"),
}
PARAMETER = re.compile(r"\{([^{}]+)\}")


def generate_native(command: list[str], staging: Path, overlay_root: Path) -> tuple[dict[str, str], dict]:
    """Generate route constants and restore the corresponding SDK source."""
    subprocess.run([
        *command, "generate", "-g", "openapi", "-i", "/workspace/census.yaml",
        "-o", "/workspace/normalized",
    ], check=True)
    contract = json.loads((staging / "normalized/openapi.json").read_text(encoding="utf-8"))
    routes = {
        endpoint["get"]["operationId"]: path
        for path, endpoint in contract["paths"].items()
        if "get" in endpoint and endpoint["get"]["operationId"] in OPERATIONS
    }
    for operation, parameters in OPERATIONS.items():
        if tuple(PARAMETER.findall(routes[operation])) != parameters:
            raise ValueError(f"Unexpected {operation} path parameters in the Census contract")

    targets = {"c": "C", "cpp": "C++", "csharp": ".NET for C# and VB.NET", "gdscript": "GDScript"}
    for target in targets:
        shutil.copytree(overlay_root / target, staging / target, dirs_exist_ok=True)

    native = ['/* Generated from openapi/census.yaml. */', '#pragma once', '']
    managed = ['// Generated from openapi/census.yaml.', 'namespace Blackclaw.Census;', '', 'internal static class CensusRoutes', '{']
    for operation in OPERATIONS:
        path = routes[operation]
        macro = re.sub(r"(?<!^)(?=[A-Z])", "_", operation).upper()
        native.append(f"#define BC_{macro} {json.dumps(PARAMETER.sub('%s', path))}")
        managed.append(f"    public const string {operation[0].upper() + operation[1:]} = {json.dumps(path)};")
    managed.append("}")
    (staging / "c/src/census_routes.h").write_text("\n".join(native) + "\n", encoding="utf-8")
    (staging / "csharp/CensusRoutes.cs").write_text("\n".join(managed) + "\n", encoding="utf-8")
    godot = ["extends RefCounted", "## Generated from openapi/census.yaml.", ""]
    for operation in OPERATIONS:
        name = re.sub(r"(?<!^)(?=[A-Z])", "_", operation).upper()
        godot.append(f"const {name} := {json.dumps(PARAMETER.sub('%s', routes[operation]))}")
    addon = staging / "gdscript/addons/blackclaw_census"
    (addon / "census_routes.gd").write_text("\n".join(godot) + "\n", encoding="utf-8")
    stream = contract["x-blackclaw-event-stream"]
    tokens = {
        "@CENSUS_EVENT_ENDPOINT@": stream["endpoint"],
        "@CENSUS_EVENT_SERVICE@": stream["subscription"]["service"],
        "@CENSUS_EVENT_ACTION@": stream["subscription"]["action"],
    }
    tokens.update(
        {f"@CENSUS_NAMESPACE_{key.upper()}@": value for key, value in contract["x-blackclaw-namespaces"].items()}
    )
    return targets, tokens


def materialize_overlay(source: Path, destination: Path, tokens: dict[str, str]) -> None:
    """Copy maintained SDK source and populate constants from the contract."""
    for entry in source.rglob("*"):
        if not entry.is_file():
            continue
        output = destination / entry.relative_to(source)
        output.parent.mkdir(parents=True, exist_ok=True)
        text = entry.read_text(encoding="utf-8")
        for token, replacement in tokens.items():
            text = text.replace(token, replacement)
        output.write_text(text, encoding="utf-8")
