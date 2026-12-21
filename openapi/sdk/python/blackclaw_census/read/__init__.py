"""Read-only Census snapshots and product lookups."""

from .census_client import CensusClient, CensusError, Character, Eq2Client, Tournament
from .event_subscription import EventSubscription

EQ2 = "@CENSUS_NAMESPACE_EQ2@"
PS2_PC = "@CENSUS_NAMESPACE_PS2_PC@"
PS2_PLAYSTATION_US = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@"
PS2_PLAYSTATION_EU = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@"
DCUO = "@CENSUS_NAMESPACE_DCUO@"
MTGO = "@CENSUS_NAMESPACE_MTGO@"

__all__ = [
    "CensusClient", "CensusError", "Character", "Eq2Client", "EventSubscription", "Tournament",
    "EQ2", "PS2_PC", "PS2_PLAYSTATION_US", "PS2_PLAYSTATION_EU", "DCUO", "MTGO",
]
