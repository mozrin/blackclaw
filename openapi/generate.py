"""Regenerate the three SDKs with a pinned OpenAPI Generator container."""

import shutil
import subprocess
import tempfile
from pathlib import Path

IMAGE = "openapitools/openapi-generator-cli:v7.22.0"
DART_IMAGE = "dart:3.14.4"
GENERATORS = {
    "dart-dio": "Dart with Dio",
    "typescript-axios": "TypeScript with Axios",
    "python": "Python",
}


def replace_generated_code(path: Path, original: str, replacement: str, count: int) -> None:
    """Apply a known generator correction and fail if its template changes."""
    source = path.read_text(encoding="utf-8")
    if source.count(original) != count:
        raise ValueError(f"Unexpected generator output in {path.name}: {original}")
    path.write_text(source.replace(original, replacement), encoding="utf-8")


def fix_wire_serialization(staging: Path) -> None:
    """Ensure all clients use Census query names and preserve raw JSON records."""
    python_api = staging / "python/blackclaw_census/api/census_api.py"
    replace_generated_code(
        python_api, "_query_params.append(('filters', filters))",
        "_query_params.extend(filters.items())", 2,
    )

    dart_package = staging / "dart-dio/pubspec.yaml"
    replace_generated_code(dart_package, ">=3.5.0 <4.0.0", ">=3.8.0 <4.0.0", 1)
    dart_api = staging / "dart-dio/lib/src/api/census_api.dart"
    replace_generated_code(
        dart_api, "if (filters != null) r'filters': filters,", "...?filters,", 2,
    )
    replace_generated_code(
        dart_api,
        "deserialize<Map<String, Object>, Object>(rawData, 'Map<String, Object>', growable: true)",
        "Map<String, Object?>.from(rawData as Map)",
        1,
    )
    replace_generated_code(dart_api, "Map<String, Object>", "Map<String, Object?>", 4)
    for parameter, occurrences in (("serviceId", 3), ("namespace", 3), ("collection", 2)):
        replace_generated_code(
            dart_api, f"{parameter}.toString()", f"Uri.encodeComponent({parameter})",
            occurrences,
        )


def prepare_package(package: Path) -> None:
    """Remove unused release scaffolding and normalize generated source."""
    for relative in (
        ".gitlab-ci.yml", ".travis.yml", ".openapi-generator-ignore",
        ".openapi-generator/FILES", "git_push.sh", "test-requirements.txt", "tox.ini",
    ):
        (package / relative).unlink(missing_ok=True)
    workflows = package / ".github"
    if workflows.exists():
        shutil.rmtree(workflows)

    for path in package.rglob("*"):
        if path.is_file() and path.suffix in {".dart", ".py", ".ts", ".yaml"}:
            source = path.read_text(encoding="utf-8")
            clean = "\n".join(line.rstrip() for line in source.splitlines()).rstrip()
            path.write_text(f"{clean}\n", encoding="utf-8")


def main() -> None:
    """Validate and generate in isolation before replacing generated files."""
    openapi = Path(__file__).resolve().parent
    packages = openapi.parent / "packages"
    packages.mkdir(exist_ok=True)

    with tempfile.TemporaryDirectory(dir=packages, prefix=".generation-") as directory:
        staging = Path(directory)
        for config in ("census.yaml", *(f"{name}.yaml" for name in GENERATORS)):
            shutil.copy2(openapi / config, staging / config)

        docker = [
            "docker", "run", "--rm", "--user",
            f"{staging.stat().st_uid}:{staging.stat().st_gid}",
            "--volume", f"{staging}:/workspace",
        ]
        command = [*docker, IMAGE]
        subprocess.run(
            [*command, "validate", "-i", "/workspace/census.yaml"], check=True
        )
        for generator in GENERATORS:
            subprocess.run(
                [
                    *command, "generate", "-c", f"/workspace/{generator}.yaml",
                    "--global-property",
                    "apiTests=false,modelTests=false,apiDocs=false,modelDocs=false",
                ],
                check=True,
            )

        fix_wire_serialization(staging)
        dart_lock = packages / "dart-dio/pubspec.lock"
        pub_get = "dart pub get"
        if dart_lock.is_file():
            shutil.copy2(dart_lock, staging / "dart-dio/pubspec.lock")
            pub_get += " --enforce-lockfile"
        subprocess.run(
            [
                *docker, "--workdir", "/workspace/dart-dio", "--env", "HOME=/tmp",
                "--env", "PUB_CACHE=/tmp/pub-cache", DART_IMAGE,
                "sh", "-c", f"{pub_get} && dart run build_runner build",
            ],
            check=True,
        )
        shutil.rmtree(staging / "dart-dio/.dart_tool")

        for generator, title in GENERATORS.items():
            sdk = staging / generator
            (sdk / "README.md").write_text(
                f"# Blackclaw for {title}\n\n"
                "Generated client for the public Daybreak Census API.\n\n"
                "- [Installation and usage](https://github.com/mozrin/blackclaw/wiki/Quickstart)\n"
                f"- [Runnable example](../../examples/{generator}/)\n"
                "- [OpenAPI contract](../../openapi/census.yaml)\n",
                encoding="utf-8",
            )
            prepare_package(sdk)
            destination = packages / generator
            if destination.exists():
                shutil.rmtree(destination)
            sdk.rename(destination)


if __name__ == "__main__":
    main()
