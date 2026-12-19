"""Fetch a PlanetSide 2 faction directly through the generated Census SDK."""

import json
import os

from blackclaw_census import ApiClient, CensusApi
from blackclaw_census.exceptions import OpenApiException


def main() -> None:
    """Print the requested faction or exit with a diagnostic."""
    service_id = os.environ.get("CENSUS_SERVICE_ID", "example")
    with ApiClient() as client:
        try:
            response = CensusApi(client).get_records(
                service_id=service_id,
                namespace="ps2:v2",
                collection="faction",
                filters={"faction_id": "1"},
                c_limit=1,
                c_show="faction_id,name",
                _request_timeout=10,
            )
        except OpenApiException as error:
            raise SystemExit(f"Census request failed ({type(error).__name__}).") from None

    rows = response.get("faction_list")
    if (
        not isinstance(rows, list)
        or len(rows) != 1
        or not isinstance(rows[0], dict)
        or str(rows[0].get("faction_id")) != "1"
    ):
        raise SystemExit("Census did not return the requested faction.")

    print(json.dumps(rows[0], indent=2))


if __name__ == "__main__":
    main()
