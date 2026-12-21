extends RefCounted
## Prepares and decodes a PlanetSide 2 event subscription.

const Codec := preload("census_json.gd")


static func prepare(service_id: String, characters: Array[String], worlds: Array[String],
		environment: String = "ps2", events: Array[String] = ["all"], match_both: bool = false) -> Dictionary:
	if characters.is_empty() and worlds.is_empty():
		return {"ok": false, "kind": "request", "message": "Select a character or world."}
	var url := "@CENSUS_EVENT_ENDPOINT@?environment=" + environment.uri_encode()
	url += "&service-id=" + ("s:" + service_id).uri_encode()
	var message := JSON.stringify({
		"service": "@CENSUS_EVENT_SERVICE@",
		"action": "@CENSUS_EVENT_ACTION@",
		"characters": characters,
		"worlds": worlds,
		"eventNames": events,
		"logicalAndCharactersWithWorlds": match_both,
	})
	return {"ok": true, "url": url, "message": message}


static func decode(frame: String) -> Dictionary:
	return Codec.parse_document(frame)
