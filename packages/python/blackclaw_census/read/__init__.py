"""Read-only Census snapshots and product lookups."""

from .census_client import CensusClient, CensusError, Character, Eq2Client, Tournament
from .event_subscription import EventSubscription

EQ2 = "eq2"
PS2_PC = "ps2:v2"
PS2_PLAYSTATION_US = "ps2ps4us:v2"
PS2_PLAYSTATION_EU = "ps2ps4eu:v2"
DCUO = "dcuo:v1"
MTGO = "mtgo:v1"

__all__ = [
    "CensusClient", "CensusError", "Character", "Eq2Client", "EventSubscription", "Tournament",
    "EQ2", "PS2_PC", "PS2_PLAYSTATION_US", "PS2_PLAYSTATION_EU", "DCUO", "MTGO",
]
