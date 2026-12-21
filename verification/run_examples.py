"""Build SDKs and run their examples against the shared Census fixtures."""

import argparse
import json
import subprocess
from concurrent.futures import ThreadPoolExecutor
from http.server import ThreadingHTTPServer
from pathlib import Path
from threading import Thread

from fixture_server import CensusFixtureHandler, FIXTURES


ROOT = Path(__file__).resolve().parent.parent
COPY_WORKSPACE = "mkdir /tmp/fixture && cp -r /work/packages /work/examples /tmp/fixture"
NATIVE_DEPS = (
    "apt-get update -qq && apt-get install -y -qq build-essential cmake pkg-config libcurl4-openssl-dev libjansson-dev"
)
DOTNET_IMAGE = "mcr.microsoft.com/dotnet/sdk:10.0-noble"
EXAMPLES = {
    "dart": ("dart:3.14.4", f"{COPY_WORKSPACE} && cd /tmp/fixture/examples/dart-dio && dart pub get && dart run main.dart"),
    "go": ("golang:1.27.3", "cd /work/verification/go && go test ./... && cd /work/examples/go && go run ."),
    "gdscript": (
        "python:3.13-slim",
        "export GODOT_SILENCE_ROOT_WARNING=1 && python /work/verification/install_godot.py /tmp/godot && "
        "cp -R /work/examples/gdscript /tmp/fixture && mkdir -p /tmp/fixture/addons && "
        "cp -R /work/packages/gdscript/addons/blackclaw_census /tmp/fixture/addons/ && "
        "/tmp/godot --headless --path /tmp/fixture --import && /tmp/godot --headless --path /tmp/fixture --script main.gd",
    ),
    "kotlin": ("gradle:8.14-jdk21", f"{COPY_WORKSPACE} && cd /tmp/fixture/examples/kotlin && gradle --no-daemon run"),
    "php": ("composer:2.11.3", f"{COPY_WORKSPACE} && cd /tmp/fixture/packages/php && composer install --no-interaction && php /tmp/fixture/examples/php/main.php"),
    "python": (
        "python:3.13-slim",
        "cp -r /work/packages/python /tmp/sdk && python -m pip install -q --target /tmp/deps /tmp/sdk && "
        "PYTHONPATH=/tmp/deps python /work/verification/test_read.py && PYTHONPATH=/tmp/deps python /work/examples/python/main.py",
    ),
    "rust": ("rust:1-slim-bookworm", f"{COPY_WORKSPACE} && cd /tmp/fixture/examples/rust && cargo run --jobs 3"),
    "swift": ("swift:6.2", "cd /work/examples/swift/census-example && swift run --scratch-path /tmp/build -j 3"),
    "typescript": (
        "node:24-alpine",
        f"{COPY_WORKSPACE} && cd /tmp/fixture/packages/typescript-axios && npm install --ignore-scripts && "
        "npm run build && cd /tmp/fixture/examples/typescript-axios && node main.ts",
    ),
    "c": (
        "debian:bookworm-slim",
        f"{NATIVE_DEPS} && cmake -S /work/examples/c -B /tmp/build && cmake --build /tmp/build && "
        "cmake --install /tmp/build/blackclaw --prefix /tmp/install && /tmp/build/blackclaw-c-example",
    ),
    "cpp": (
        "debian:bookworm-slim",
        f"{NATIVE_DEPS} && cmake -S /work/examples/cpp -B /tmp/build && cmake --build /tmp/build && "
        "cmake --install /tmp/build/blackclaw --prefix /tmp/install && /tmp/build/blackclaw-cpp-example",
    ),
    "csharp": (
        DOTNET_IMAGE,
        f"{COPY_WORKSPACE} && cd /tmp/fixture && dotnet pack -o /tmp/dist packages/csharp/Blackclaw.Census.csproj && "
        "dotnet run --project examples/csharp/Example.csproj",
    ),
    "vbnet": (
        DOTNET_IMAGE,
        f"{COPY_WORKSPACE} && cd /tmp/fixture && dotnet run --project examples/vbnet/Example.vbproj",
    ),
}


def run_example(language: str, image: str, script: str, endpoint: str) -> tuple[str, bool, str]:
    """Build in a temporary Docker container and verify the example output."""
    command = [
        "docker", "run", "--rm", "--network", "host",
        "--env", f"CENSUS_BASE_URL={endpoint}",
        "--env", "CENSUS_CHARACTER_ID=9007199254740993",
        "--env", f"CENSUS_EVENT_FIXTURE={json.dumps(FIXTURES['stream_event'])}",
        "--volume", f"{ROOT}:/work:ro",
        image, "sh", "-c", script,
    ]
    result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False)
    expected = (
        "Vanu Sovereignty", "9007199254740993", "Fixture", "125", "Example",
        "Event: 9007199254740997", "Tournament: Fixture tournament",
    )
    return language, result.returncode == 0 and all(value in result.stdout for value in expected), result.stdout


def main() -> int:
    """Run the selected fixture checks with a loopback HTTP server."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("languages", nargs="*", metavar="LANGUAGE")
    parser.add_argument("--jobs", type=int, default=3)
    args = parser.parse_args()
    languages = args.languages or list(EXAMPLES)
    for language in languages:
        if language not in EXAMPLES:
            parser.error(f"unknown language {language}; choices: {', '.join(EXAMPLES)}")
    if args.jobs < 1:
        parser.error("--jobs must be positive")

    with ThreadingHTTPServer(("127.0.0.1", 0), CensusFixtureHandler) as server:
        worker = Thread(target=server.serve_forever)
        worker.start()
        try:
            endpoint = f"http://127.0.0.1:{server.server_port}"
            with ThreadPoolExecutor(max_workers=args.jobs) as pool:
                runs = [pool.submit(run_example, language, *EXAMPLES[language], endpoint) for language in languages]
                failed = False
                for run in runs:
                    language, passed, output = run.result()
                    print(f"{language}: {'passed' if passed else 'failed'}", flush=True)
                    if not passed:
                        print(output, flush=True)
                        failed = True
        finally:
            server.shutdown()
            worker.join()
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
