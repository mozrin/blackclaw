"""Serve deterministic Census responses for local cross-SDK verification."""

import argparse
import base64
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlsplit


FIXTURES = json.loads(Path(__file__).with_name("census-fixtures.json").read_text(encoding="utf-8"))
IMAGE = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNQmLABAAI0AWFO/FqaAAAAAElFTkSuQmCC"
)


class CensusFixtureHandler(BaseHTTPRequestHandler):
    """Match the read-only routes and preserve exact integer test data."""

    def do_GET(self) -> None:
        """Return a fixture matching the decoded Census request."""
        url = urlsplit(self.path)
        parts = [unquote(value) for value in url.path.strip("/").split("/")]
        parameters = parse_qs(url.query, keep_blank_values=True)
        if parts == ["files", "ps2", "images", "static", "5391.png"]:
            self.send_document(200, "image/png", IMAGE)
            return
        if parts and parts[0].startswith("s:"):
            if parts[0] not in ("s:example", "s:blackclawfixture"):
                self.send_fixture("http_error", 404)
                return
            parts = parts[1:]

        path = parts
        if path and path[0] in ("json", "xml"):
            wire_format, *path = path
        else:
            wire_format = "json"
        if len(path) < 2 or path[0] not in ("get", "count"):
            self.send_fixture("http_error", 404)
            return

        verb, namespace, *record_path = path
        if wire_format == "xml":
            xml = b'<error>No data found.</error>' if namespace == "upstream-error" else b'<faction_list returned="1"><faction faction_id="1"/></faction_list>'
            self.send_document(200, "application/xml", xml)
            return
        if namespace == "unavailable":
            self.send_fixture("http_error", 503)
            return
        if namespace == "upstream-error":
            self.send_fixture("census_error")
            return
        if not record_path:
            if namespace in ("ps2:v2", "ps2ps4us:v2", "ps2ps4eu:v2"):
                self.send_fixture("ps2_inventory")
            else:
                self.send_fixture("inventory")
            return

        collection, *identifiers = record_path
        if verb == "count":
            if collection == "unsupported-string":
                self.send_document(200, "application/json", b'{"count":"-1"}')
                return
            self.send_fixture("unsupported_count" if collection == "map" else "count")
            return
        if (namespace, collection) == ("future:v3", "future.collection"):
            repeated = {"level": ["]10", "[50"]}
            if parameters == repeated:
                self.send_fixture("collection")
                return
            page = parameters.get("c:start", ["0"])[0]
            if not identifiers and parameters != {
                "name": ["A+B & C"],
                "c:start": [page],
                "c:limit": ["1"],
                "c:show": ["id,children"],
                "c:sort": ["id:-1"],
                "c:join": ["parent^list:1"],
                "c:resolve": ["parent"],
            }:
                self.send_fixture("http_error", 400)
                return
            self.send_fixture("empty" if page == "2" else "collection")
            return
        if (namespace, collection) == ("eq2", "item"):
            if identifiers and identifiers[0] != "9007199254740997":
                self.send_document(200, "application/json", b'{"item_list":[],"returned":0}')
            else:
                self.send_fixture("eq2_item")
            return
        if (namespace, collection) == ("eq2", "alternateadvancement"):
            self.send_fixture("eq2_advancement" if parameters.get("id") == ["11"] else "empty")
            return
        if (namespace, collection) == ("eq2", "character"):
            variants = {
                "missing": "empty",
                "omitted": "omitted_level",
                "null": "null_level",
                "last-killer-source": "eq2_killer_source",
                "last-killer-unavailable": "eq2_unavailable_killer_source",
                "2628522413616": "eq2_killer",
                "2628522413617": "empty",
            }
            identifier = identifiers[0] if identifiers else parameters.get("id", [""])[0]
            self.send_fixture(variants.get(identifier, "eq2_character"))
            return
        if namespace in ("ps2:v2", "ps2ps4us:v2", "ps2ps4eu:v2") and collection == "faction":
            self.send_fixture("ps2_faction")
            return
        if namespace.startswith("ps2") and collection == "item":
            self.send_fixture("ps2_item")
            return
        if (namespace, collection) == ("dcuo:v1", "character"):
            self.send_fixture("dcuo_character")
            return
        if (namespace, collection) == ("mtgo:v1", "tournament_calendar"):
            self.send_fixture("mtgo_tournament")
            return
        self.send_fixture("http_error", 404)

    def send_fixture(self, name: str, status: int = 200) -> None:
        """Send one JSON fixture without altering numeric values."""
        self.send_document(status, "application/json", json.dumps(FIXTURES[name]).encode("utf-8"))

    def send_document(self, status: int, media_type: str, body: bytes) -> None:
        """Send the requested fixture response with its media type."""
        self.send_response(status)
        self.send_header("Content-Type", media_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def main() -> None:
    """Start a loopback fixture server and print its address."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=0)
    options = parser.parse_args()
    with ThreadingHTTPServer(("127.0.0.1", options.port), CensusFixtureHandler) as server:
        print(f"http://127.0.0.1:{server.server_port}", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
