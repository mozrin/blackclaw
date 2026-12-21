"""Read Census records through the generated public API."""

from collections.abc import Mapping
from dataclasses import dataclass
from types import MappingProxyType
from typing import Any

from blackclaw_census.api.public_census_api import PublicCensusApi
from blackclaw_census.api_client import ApiClient


Query = dict[str, str] | list[tuple[str, str]]
Document = Mapping[str, Any]


class CensusError(RuntimeError):
    """Census reported an error inside its HTTP response."""

    def __init__(self, document: Document) -> None:
        self.document = document
        super().__init__(document.get("errorMessage") or document.get("error") or "Census reported an error")


@dataclass(frozen=True)
class Character:
    """Common character fields alongside the complete record."""

    id: str
    name: str | None
    level: int | None
    raw: Document


@dataclass(frozen=True)
class Tournament:
    """Common tournament fields alongside the complete record."""

    id: str
    description: str | None
    raw: Document


class CensusClient:
    """Use an existing API client to read any Census namespace and collection."""

    def __init__(self, service_id: str, api_client: ApiClient) -> None:
        self._service_id = service_id
        self._api = PublicCensusApi(api_client)

    def discover(self, namespace: str) -> Document:
        """Return the advertised collection inventory."""
        return _document(self._api.discover_collections(self._service_id, namespace))

    def query(self, namespace: str, collection: str, query: Query | None = None) -> Document:
        """Query a collection, including repeatable filters when given a list of pairs."""
        return _document(self._api.query_collection(self._service_id, namespace, collection, query))

    def lookup(self, namespace: str, collection: str, id: str, query: Query | None = None) -> Document:
        """Read a record by its opaque path identifier."""
        return _document(self._api.lookup_record(self._service_id, namespace, collection, id, query))

    def count(self, namespace: str, collection: str, query: Query | None = None) -> int | None:
        """Return the record count or None for the Census unsupported sentinel."""
        value = _integer(_document(self._api.count_collection(
            self._service_id, namespace, collection, query
        )).get("count"))
        if value is None:
            raise ValueError("Census returned an invalid count")
        return None if value < 0 else value

    def character(self, namespace: str, id: str) -> Character | None:
        """Read a character using the identifier field and level shape of its product."""
        if namespace == "eq2":
            reply = self.lookup(namespace, "character", id)
        else:
            reply = self.query(namespace, "character", {"character_id": id, "c:limit": "1"})
        record = _first_record(reply, "character_list")
        if record is None:
            return None
        name = record.get("name")
        if isinstance(name, Mapping):
            name = name.get("first")

        if namespace == "eq2":
            level = _nested(record, "type", "level")
        elif namespace.split(":", 1)[0] in ("ps2", "ps2ps4us", "ps2ps4eu"):
            level = _nested(record, "battle_rank", "value")
        else:
            level = record.get("level")
        id_field = "id" if namespace == "eq2" else "character_id"
        return Character(str(record.get(id_field, id)), name if isinstance(name, str) else None, _integer(level), record)

    def tournament(self, id: str, namespace: str = "mtgo:v1") -> Tournament | None:
        """Read a Magic Online tournament by its identifier."""
        reply = self.query(namespace, "tournament_calendar", {"tournamentid": id, "c:limit": "1"})
        record = _first_record(reply, "tournament_calendar_list")
        if record is None:
            return None
        description = record.get("description")
        return Tournament(str(record.get("tournamentid", id)), description if isinstance(description, str) else None, record)


class Eq2Client:
    """Convenience interface for EverQuest II."""

    def __init__(self, service_id: str, api_client: ApiClient) -> None:
        self._census = CensusClient(service_id, api_client)

    def character(self, id: str) -> Character | None:
        """Read a character or return None if Census returned an empty list."""
        return self._census.character("eq2", id)


def _document(value: Any) -> Document:
    if not isinstance(value, dict):
        raise ValueError("Census returned a JSON value instead of an object")
    document = _freeze(value)
    if any(document.get(key) is not None for key in ("error", "errorCode", "errorMessage")):
        raise CensusError(document)
    return document


def _freeze(value: Any) -> Any:
    if isinstance(value, dict):
        return MappingProxyType({key: _freeze(child) for key, child in value.items()})
    if isinstance(value, list):
        return tuple(_freeze(child) for child in value)
    return value


def _first_record(document: Document, key: str) -> Document | None:
    rows = document.get(key)
    if not isinstance(rows, tuple) or (rows and not isinstance(rows[0], Mapping)):
        raise ValueError(f"Census returned an invalid {key}")
    return rows[0] if rows else None


def _nested(record: Document, parent: str, key: str) -> Any:
    item = record.get(parent)
    return item.get(key) if isinstance(item, Mapping) else None


def _integer(value: Any) -> int | None:
    if type(value) is int:
        return value
    if isinstance(value, str):
        try:
            return int(value)
        except ValueError:
            return None
    return None
