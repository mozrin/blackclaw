"""Regenerate the Census SDKs with a pinned OpenAPI Generator container."""

import json
import shutil
import subprocess
import tempfile
from pathlib import Path

from public_wire import fix_public_wire, fix_xml_wire, replace_generated_code
from native_targets import generate_native, materialize_overlay

IMAGE = "openapitools/openapi-generator-cli:v7.22.0"
DART_IMAGE = "dart:3.14.4"
GENERATORS = {
    "dart-dio": "Dart with Dio",
    "typescript-axios": "TypeScript with Axios",
    "python": "Python",
    "rust": "Rust",
    "go": "Go",
    "kotlin": "Kotlin",
    "swift": "Swift",
    "php": "PHP",
}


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


    rust_api = staging / "rust/src/apis/census_api.rs"
    replace_generated_code(
        rust_api, 'req_builder.query(&[("filters", &serde_json::to_string(param_value)?)])',
        "req_builder.query(param_value)", 2,
    )
    replace_generated_code(
        staging / "rust/Cargo.toml",
        '# Override this license by providing a License Object in the OpenAPI.\nlicense = "Unlicense"\n',
        "", 1,
    )

    replace_generated_code(
        staging / "go/api_census.go",
        'parameterAddToHeaderOrQuery(localVarQueryParams, "filters", r.filters, "form", "")',
        "for name, value := range *r.filters {\n\t\t\tlocalVarQueryParams.Set(name, value)\n\t\t}",
        2,
    )
    kotlin = staging / "kotlin/src/main/kotlin/io/github/mozrin/blackclaw/census"
    replace_generated_code(
        kotlin / "apis/CensusApi.kt", 'put("filters", toMultiValue(filters.toList(), ""))',
        "filters.forEach { (name, value) -> put(name, listOf(value)) }", 2,
    )
    replace_generated_code(
        staging / "kotlin/build.gradle",
        'maven { url "https://repo1.maven.org/maven2" }', "mavenCentral()", 2,
    )

    swift_api = staging / "swift/Sources/BlackclawCensus/APIs/CensusAPI.swift"
    replace_generated_code(
        swift_api,
        '            "filters": (wrappedValue: filters?.asParameter(codableHelper: apiConfiguration.codableHelper), isExplode: true),\n',
        "", 2,
    )
    replace_generated_code(
        swift_api,
        "        localVariableUrlComponents?.queryItems = APIHelper.mapValuesToQueryItems([\n        ])\n",
        "", 1,
    )
    for response in ("RecordCount", "[String: JSONValue]"):
        replace_generated_code(
            swift_api,
            f"        let localVariableRequestBuilder: RequestBuilder<{response}>",
            "        if let filters {\n"
            "            let options = localVariableUrlComponents?.queryItems ?? []\n"
            "            localVariableUrlComponents?.queryItems = filters.sorted { $0.key < $1.key }\n"
            "                .map { URLQueryItem(name: $0.key, value: $0.value) } + options\n"
            "        }\n"
            "        if let query = localVariableUrlComponents?.percentEncodedQuery {\n"
            '            localVariableUrlComponents?.percentEncodedQuery = query.replacingOccurrences(of: "+", with: "%2B")\n'
            "        }\n\n"
            f"        let localVariableRequestBuilder: RequestBuilder<{response}>",
            1,
        )

    swift_transport = swift_api.parent.parent / "Infrastructure/URLSessionImplementations.swift"
    replace_generated_code(
        swift_transport,
        "#if !os(macOS)\nimport MobileCoreServices\n#endif",
        "#if canImport(FoundationNetworking)\nimport FoundationNetworking\n#endif\n"
        "#if canImport(MobileCoreServices)\nimport MobileCoreServices\n"
        "#elseif canImport(CoreServices)\nimport CoreServices\n#endif",
        1,
    )
    replace_generated_code(
        swift_transport,
        "            if let uti = UTTypeCreatePreferredIdentifierForTag",
        "            #if canImport(MobileCoreServices) || canImport(CoreServices)\n"
        "            if let uti = UTTypeCreatePreferredIdentifierForTag",
        1,
    )
    replace_generated_code(
        swift_transport,
        '                return mimetype as String\n            }\n            return "application/octet-stream"',
        '                return mimetype as String\n            }\n            #endif\n'
        '            return "application/octet-stream"',
        1,
    )

    replace_generated_code(
        swift_transport,
        '        return "application/octet-stream"\n    }\n\n}',
        '        #if canImport(UniformTypeIdentifiers)\n'
        '        return "application/octet-stream"\n        #endif\n    }\n\n}',
        1,
    )

    typescript = staging / "typescript-axios/package.json"
    replace_generated_code(typescript, '"axios": "^1.15.2"', '"axios": "^1.20.0"', 1)
    replace_generated_code(
        typescript, '"typescript": "^4.0 || ^5.0"', '"typescript": "^4.1.6 || ^5.0"', 1,
    )
    replace_generated_code(
        typescript.with_name("common.ts"),
        "return <T = unknown, R = AxiosResponse<T>>"
        "(axios: AxiosInstance = globalAxios, basePath: string = BASE_PATH) => {",
        "return <T = unknown, R = AxiosResponse<T>>(\n"
        "        axios: AxiosInstance = globalAxios,\n"
        "        basePath: string = BASE_PATH,\n"
        "    ): Promise<R> => {",
        1,
    )
    replace_generated_code(
        typescript.with_name("common.ts"),
        "        return axios.request<T, R>(axiosRequestArgs);",
        "        // The wrapper supplies R explicitly, outside Axios's private default-response type.\n"
        "        return axios.request<T, R>(axiosRequestArgs) as Promise<R>;",
        1,
    )
    python_package = staging / "python"
    replace_generated_code(
        python_package / "pyproject.toml", 'requires-python = ">=3.9"',
        'requires-python = ">=3.10"', 1,
    )
    replace_generated_code(
        python_package / "pyproject.toml", "urllib3 (>=2.1.0,<3.0.0)",
        "urllib3 (>=2.8.1,<3.0.0)", 1,
    )
    replace_generated_code(
        python_package / "pyproject.toml", 'pytest = ">= 7.2.1"', 'pytest = ">= 9.0.3"', 1,
    )
    replace_generated_code(python_package / "pyproject.toml", 'tox = ">= 3.9.0"\n', "", 1)
    for name in ("requirements.txt", "setup.py"):
        replace_generated_code(
            python_package / name, "urllib3 >= 2.1.0, < 3.0.0",
            "urllib3 >= 2.8.1, < 3.0.0", 1,
        )

    composer = staging / "php/composer.json"
    manifest = json.loads(composer.read_text(encoding="utf-8"))
    manifest["name"] = "mozrin/blackclaw-census"
    manifest["homepage"] = "https://github.com/mozrin/blackclaw"
    manifest["require"]["php"] = "~8.4.27 || ~8.5.12"
    manifest["require"]["guzzlehttp/guzzle"] = "^7.19.1"
    manifest["require"]["guzzlehttp/psr7"] = "^2.13.8"
    del manifest["require-dev"], manifest["autoload-dev"], manifest["license"]
    composer.write_text(json.dumps(manifest, indent=4) + "\n", encoding="utf-8")


def prepare_package(package: Path) -> None:
    """Remove unused release scaffolding and normalize generated source."""
    for relative in (
        ".gitlab-ci.yml", ".travis.yml", ".openapi-generator-ignore",
        ".openapi-generator/FILES", "git_push.sh", "test-requirements.txt", "tox.ini",
        "Cartfile", "BlackclawCensus.podspec", "project.yml", "phpunit.xml.dist", ".php-cs-fixer.dist.php",
    ):
        (package / relative).unlink(missing_ok=True)
    workflows = package / ".github"
    if workflows.exists():
        shutil.rmtree(workflows)

    for path in package.rglob("*"):
        if path.is_file() and path.suffix in {".dart", ".py", ".ts", ".yaml", ".php", ".kt", ".swift", ".rs", ".go", ".toml"}:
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
        fix_public_wire(staging)
        fix_xml_wire(staging)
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

        native_targets, contract_tokens = generate_native(command, staging, openapi / "sdk")
        for generator, title in {**GENERATORS, **native_targets}.items():
            sdk = staging / generator
            overlay = openapi / "sdk" / generator
            if overlay.is_dir():
                materialize_overlay(overlay, sdk, contract_tokens)
            readme = sdk / "README.md"
            if not readme.exists() or generator in GENERATORS:
                readme.write_text(
                    f"# Blackclaw for {title}\n\n"
                    "Generated client for the public Daybreak Census API.\n\n"
                    "- [Installation and usage](https://github.com/mozrin/blackclaw/wiki/Quickstart)\n"
                    f"- [Runnable example](../../examples/{generator}/)\n"
                    f"- [SDK reference](https://github.com/mozrin/blackclaw/wiki/SDK-{generator})\n"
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
