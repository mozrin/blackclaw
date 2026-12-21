"""Read a discovered collection and a typed EverQuest II character."""

import os

from blackclaw_census import ApiClient, Configuration
from blackclaw_census.read import CensusClient, Eq2Client


def main() -> None:
    """Run the read-only SDK example against Census or a configured fixture."""
    service_id = os.environ.get("CENSUS_SERVICE_ID", "example")
    config = Configuration(host=os.environ.get("CENSUS_BASE_URL", "https://census.daybreakgames.com"))
    with ApiClient(config) as transport:
        census = CensusClient(service_id, transport)
        namespace = "ps2:v2"
        inventory = census.discover(namespace)
        collection = next(entry["name"] for entry in inventory["datatype_list"] if entry["name"] == "faction")
        document = census.query(namespace, collection, {"faction_id": "1", "c:limit": "1"})
        print(document[f"{collection}_list"][0]["name"]["en"])

        eq2 = Eq2Client(service_id, transport)
        character = eq2.character(os.environ.get("CENSUS_CHARACTER_ID", "450971707027"))
        if character is not None:
            print(character.id, character.name, character.level, character.raw.get("locationdata", {}).get("world"))


if __name__ == "__main__":
    main()
