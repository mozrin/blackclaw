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


def generate_native(command: list[str], staging: Path, overlay_root: Path) -> dict[str, str]:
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

    targets = {"c": "C", "cpp": "C++", "csharp": ".NET for C# and VB.NET"}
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
    return targets
