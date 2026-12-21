"""Refresh Blackclaw's public Daybreak namespace inventory."""

import argparse
import json
import os
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import quote
from urllib.request import urlopen


NAMESPACES = ("eq2", "ps2:v2", "ps2ps4us:v2", "ps2ps4eu:v2", "dcuo:v1", "mtgo:v1")


def inventory(namespace: str, service_id: str) -> dict:
    """Collect collection metadata from the upstream namespace endpoint."""
    base_url = "https://census.daybreakgames.com"
    path = f"/s:{quote(service_id, safe='')}/json/get/{quote(namespace, safe=':')}/"
    with urlopen(base_url + path, timeout=15) as response:
        document = json.load(response)
    entries = document.get("datatype_list")
    if not isinstance(entries, list):
        raise RuntimeError(f"{namespace}: Census did not return a collection inventory")
    return {
        "advertised": document.get("returned"),
        "collections": sorted(entries, key=lambda entry: entry["name"]),
    }


def main() -> None:
    """Write a timestamped snapshot after all stable inventories succeed."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    service_id = os.environ.get("CENSUS_SERVICE_ID", "example")
    catalog = {
        "observed": datetime.now(timezone.utc).date().isoformat(),
        "namespaces": {name: inventory(name, service_id) for name in NAMESPACES},
    }
    args.output.write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
