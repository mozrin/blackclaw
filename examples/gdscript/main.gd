extends SceneTree
## Runs the read-only Census example on the Godot command line.

const CensusClient := preload("res://addons/blackclaw_census/census_client.gd")
const EventSubscription := preload("res://addons/blackclaw_census/event_subscription.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var service_id := _env("CENSUS_SERVICE_ID", "example")
	var base_url := _env("CENSUS_BASE_URL", "https://census.daybreakgames.com")
	var census := CensusClient.new(service_id, base_url)
	root.add_child(census)

	var found: Dictionary = await census.discover(CensusClient.PS2_PC)
	if not found.ok:
		_fail(found)
		return
	var collection := ""
	for entry: Dictionary in found.data.get("datatype_list", []):
		if entry.get("name") == "faction":
			collection = entry.name
			break
	if collection.is_empty():
		_fail("Census did not advertise the faction collection.")
		return
	var document: Dictionary = await census.query(
		CensusClient.PS2_PC, collection, [["faction_id", "1"], ["c:limit", "1"]]
	)
	if not document.ok:
		_fail(document)
		return
	var records: Array = document.data.get(collection + "_list", [])
	if records.is_empty():
		_fail("Census returned no factions.")
		return
	print(records[0].name.en)

	var result: Dictionary = await census.character(
		CensusClient.EQ2, _env("CENSUS_CHARACTER_ID", "450971707027")
	)
	if not result.ok or result.data == null:
		_fail(result)
		return
	var character: CensusClient.Character = result.data
	var location: Dictionary = character.raw.get("locationdata", {})
	print(character.id, " ", character.name, " ", character.level, " ", location.get("world", ""))

	var frame := OS.get_environment("CENSUS_EVENT_FIXTURE")
	if not frame.is_empty():
		var tournament: Dictionary = await census.tournament("9007199254740993")
		if not tournament.ok or tournament.data == null:
			_fail(tournament)
			return
		print("Tournament: ", tournament.data.description)
		var subscription := EventSubscription.prepare(
			service_id, ["9007199254740997"], [], "ps2", ["PlayerLogin"]
		)
		var event := EventSubscription.decode(frame)
		if not subscription.ok or not subscription.message.contains("PlayerLogin") or not event.ok:
			_fail("Invalid Census fixture event.")
			return
		print("Event: ", event.data.payload.character_id)

	quit()


func _fail(reason: Variant) -> void:
	if reason is Dictionary:
		printerr("Census example failed: ", reason.get("kind", "empty result"), " ", reason.get("code", ""))
	else:
		printerr("Census example failed: ", reason)
	quit(1)


static func _env(key: String, fallback: String) -> String:
	var value := OS.get_environment(key)
	return fallback if value.is_empty() else value
