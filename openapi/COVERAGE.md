# Daybreak Census coverage

Live observations on 2026-12-21 used the public `s:example` service ID and
limited or projected queries. The inventory counts below describe the
`datatype_list` returned by Census on that date. Collection visibility,
record access, and supported commands vary by product and can change.
[Daybreak Census API documentation](https://census.daybreakgames.com/).

| Product | Stable namespace | Advertised collections | Successful live record probe |
| --- | --- | ---: | --- |
| EverQuest II | `eq2` | 33 | `character` by path ID with a name and level projection |
| PlanetSide 2 PC | `ps2:v2` | 113 | `faction` by path ID, `item` with a join, `character` with a resolve |
| PlanetSide 2 PlayStation US | `ps2ps4us:v2` | 113 | `faction` by path ID |
| PlanetSide 2 PlayStation EU | `ps2ps4eu:v2` | 113 | `faction` by path ID |
| DC Universe Online | `dcuo:v1` | 11 | One `character` and one `guild` |
| Magic: The Gathering Online | `mtgo:v1` | 4 | One `tournament_calendar` record |

The documented aliases `ps2`, `ps2ps4us`, `ps2ps4eu`, `dcuo`, and `mtgo`
returned the same advertised collection names as their versioned counterparts.
Daybreak marks `ps2:v1` deprecated and the live inventory request returned
`No data found.` For a current list of collection names, call the inventory
operation for the selected namespace. The [machine-readable inventory](census-inventory.json)
records advertised collections and their upstream metadata. Refresh it with
`python3 verification/live_inventory.py openapi/census-inventory.json`.

The host also returned an inventory for the unlisted `h1z1` namespace
containing `game_status` and `game_server_status`. Daybreak's public API policy
lists only the four products above. Treat this as an upstream observation
outside supported coverage. The status records were not verified.

## Operations and controls

| Surface | Evidence and scope |
| --- | --- |
| JSON discovery and collection reads | Live inventories and bounded reads in all six stable namespaces. Explicit `/json/` lookup also verified in EQ2. |
| Count | Live `ps2:v2/faction` count returned 5. Daybreak documents collections such as `ps2:v2/map` that only support reads. |
| Filtering and projections | EQ2 character projections and indexed PlanetSide queries were live verified. Daybreak also documents repeated keys for range filters. |
| Query commands | The public query map accepts commands such as `c:start`, `c:limit`, `c:show`, `c:hide`, `c:sort`, `c:lang`, `c:join`, `c:resolve`, `c:tree`, and other upstream keys. A join and a resolve returned HTTP 200 and records. The Go and Python fixtures exercise nested response handling. |
| XML | Live `/xml/get/ps2:v2/faction/1` returned an XML document. XML discovery and count follow the documented format and verb paths. |
| Public images | Live `/files/ps2/images/static/5391.png` returned PNG data. Use a path advertised by a public Census record. |
| PlanetSide 2 event streaming | The live service reported connected in the PC, US PlayStation, and EU PlayStation environments. The PC service confirmed a scoped `PlayerLogin` subscription. A live login payload was not observed. Fixture checks exercise subscription framing and nested payload decoding. |
| Other representations and endpoints | JSONP and additional asset paths require separate verification. Daybreak's public documentation describes JSON, XML, and the public image path above. |

Use a registered service ID for normal usage. The public example ID is
throttled. Census returned upstream service-ID error bodies during this
verification. Census errors, HTTP failures, and empty lists each have
different meanings. An inventory entry is evidence of discovery and may
describe hidden or restricted data. Blackclaw observes upstream restrictions.

## Typed lookup evidence

Live projected requests returned EQ2 `name.first` and `type.level`,
PlanetSide 2 PC `name.first` and `battle_rank.value`, DCUO `name` and
`level`, and Magic Online `tournamentid` and `description`. The DCUO level
and Magic Online identifier appeared as strings. Representative lookups
matched the ID on all four products. PlayStation faction data was verified
on both platforms. The shared PlanetSide character mapping is exercised by
fixtures and was live checked on PC.


### REST requests without a service ID

The GDScript client also accepts an empty service ID and leaves the
`s:{serviceId}` segment out of REST requests. A live request for PlanetSide 2
item `80` succeeded without the segment. Daybreak documents throttling for
requests without a valid ID. PlanetSide live events use a registered service
ID according to Daybreak's streaming instructions.

[Daybreak Census documentation](https://census.daybreakgames.com/#service-id)
