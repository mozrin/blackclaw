"""Serve an exported web build and the repository's Census fixtures on loopback."""

import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import sys


sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "verification"))
from fixture_server import CensusFixtureHandler  # noqa: E402


class AppSmokeHandler(CensusFixtureHandler, SimpleHTTPRequestHandler):
    """Use the real SDK URL paths and serve web build files from an explicit root."""

    def do_GET(self) -> None:
        if self.path.startswith(("/s:", "/json/", "/xml/", "/files/")):
            CensusFixtureHandler.do_GET(self)
        else:
            SimpleHTTPRequestHandler.do_GET(self)


def main() -> None:
    """Start an ephemeral loopback listener for native or browser smoke tests."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--port", type=int, default=0)
    args = parser.parse_args()
    if not args.root.is_dir():
        parser.error(f"missing document root: {args.root}")
    handler = partial(AppSmokeHandler, directory=str(args.root.resolve()))
    with ThreadingHTTPServer(("127.0.0.1", args.port), handler) as server:
        print(f"http://127.0.0.1:{server.server_port}", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
