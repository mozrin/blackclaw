"""Prepare and decode PlanetSide 2 WebSocket messages."""

import json
from collections.abc import Mapping, Sequence
from urllib.parse import urlencode

from .census_client import Document, _freeze


class EventSubscription:
    """Supply the URL and subscribe message for a caller-managed WebSocket."""

    def __init__(
        self,
        service_id: str,
        *,
        environment: str = "ps2",
        characters: Sequence[str] = (),
        worlds: Sequence[str] = (),
        event_names: Sequence[str] = ("all",),
        match_both: bool = False,
    ) -> None:
        if not characters and not worlds:
            raise ValueError("Select a character or world for the Census subscription")
        parameters = urlencode({"environment": environment, "service-id": f"s:{service_id}"})
        self.url = f"@CENSUS_EVENT_ENDPOINT@?{parameters}"
        self.message = json.dumps({
            "service": "@CENSUS_EVENT_SERVICE@",
            "action": "@CENSUS_EVENT_ACTION@",
            "characters": list(characters),
            "worlds": list(worlds),
            "eventNames": list(event_names),
            "logicalAndCharactersWithWorlds": match_both,
        })

    @staticmethod
    def decode(frame: str | bytes) -> Document:
        """Read a status or event frame while retaining all nested fields."""
        value = json.loads(frame)
        if not isinstance(value, Mapping):
            raise ValueError("A Census event frame must be a JSON object")
        return _freeze(value)
