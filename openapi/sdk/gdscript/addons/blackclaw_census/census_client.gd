extends Node
## Read public Daybreak Census data using the Godot HTTPRequest transport.

const Codec := preload("census_json.gd")
const Routes := preload("census_routes.gd")
const EQ2 := "@CENSUS_NAMESPACE_EQ2@"
const PS2_PC := "@CENSUS_NAMESPACE_PS2_PC@"
const PS2_PLAYSTATION_US := "@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@"
const PS2_PLAYSTATION_EU := "@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@"
const DCUO := "@CENSUS_NAMESPACE_DCUO@"
const MTGO := "@CENSUS_NAMESPACE_MTGO@"


class Character extends RefCounted:
	var id: String
	var name: Variant
	var level: Variant
	var raw: Dictionary

	func _init(identifier: String, display_name: Variant, experience_level: Variant, record: Dictionary) -> void:
		id = identifier
		name = display_name
		level = experience_level
		raw = record


class Tournament extends RefCounted:
	var id: String
	var description: Variant
	var raw: Dictionary

	func _init(identifier: String, title: Variant, record: Dictionary) -> void:
		id = identifier
		description = title
		raw = record


var service_id: String
var base_url: String


func _init(configured_service_id: String = "example", endpoint: String = "https://census.daybreakgames.com") -> void:
	service_id = configured_service_id
	base_url = endpoint.trim_suffix("/")


func discover(namespace_name: String) -> Dictionary:
	return await _read(Routes.DISCOVER_COLLECTIONS, [service_id, namespace_name])


func query(namespace_name: String, collection: String, filters: Array = []) -> Dictionary:
	return await _read(Routes.QUERY_COLLECTION, [service_id, namespace_name, collection], filters)


func lookup(namespace_name: String, collection: String, identifier: String, filters: Array = []) -> Dictionary:
	return await _read(Routes.LOOKUP_RECORD, [service_id, namespace_name, collection, identifier], filters)


func count(namespace_name: String, collection: String, filters: Array = []) -> Dictionary:
	var response: Dictionary = await _read(Routes.COUNT_COLLECTION, [service_id, namespace_name, collection], filters)
	if not response.ok:
		return response
	var value: Variant = response.data.get("count")
	if value is float and value == floor(value):
		if value < 0:
			return {"ok": false, "kind": "unsupported", "data": response.data}
		return {"ok": true, "data": int(value)}
	if value is String and value.is_valid_int():
		return {"ok": true, "data": value}
	return {"ok": false, "kind": "invalid_document", "data": response.data}


func character(namespace_name: String, identifier: String) -> Dictionary:
	var response: Dictionary
	if namespace_name == EQ2:
		response = await lookup(namespace_name, "character", identifier)
	else:
		response = await query(namespace_name, "character", [["character_id", identifier], ["c:limit", "1"]])
	var result := _first_record(response, "character_list")
	if not result.ok or result.data == null:
		return result
	var record: Dictionary = result.data
	var id_field := "id" if namespace_name == EQ2 else "character_id"
	var display_name: Variant = record.get("name")
	if display_name is Dictionary:
		display_name = display_name.get("first")
	var level: Variant = record.get("level")
	if namespace_name == EQ2:
		level = _field(record.get("type"), "level")
	elif namespace_name.get_slice(":", 0) in ["ps2", "ps2ps4us", "ps2ps4eu"]:
		level = _field(record.get("battle_rank"), "value")
	if level is float and level == floor(level):
		level = int(level)
	elif level is String and level.is_valid_int():
		level = int(level)
	return {
		"ok": true,
		"data": Character.new(_identifier(record.get(id_field), identifier), display_name, level, record),
	}


func tournament(identifier: String) -> Dictionary:
	var response: Dictionary = await query(MTGO, "tournament_calendar", [["tournamentid", identifier], ["c:limit", "1"]])
	var result := _first_record(response, "tournament_calendar_list")
	if not result.ok or result.data == null:
		return result
	var record: Dictionary = result.data
	return {
		"ok": true,
		"data": Tournament.new(_identifier(record.get("tournamentid"), identifier), record.get("description"), record),
	}


func discover_xml(namespace_name: String) -> Dictionary:
	return await _request(Routes.DISCOVER_COLLECTIONS_XML, [service_id, namespace_name], [])


func collection_xml(namespace_name: String, collection: String, filters: Array = [], count_records: bool = false) -> Dictionary:
	var verb := "count" if count_records else "get"
	return await _request(Routes.READ_COLLECTION_XML, [service_id, verb, namespace_name, collection], filters)


func lookup_xml(namespace_name: String, collection: String, identifier: String, filters: Array = []) -> Dictionary:
	return await _request(Routes.LOOKUP_RECORD_XML, [service_id, namespace_name, collection, identifier], filters)


func image(product: String, directory: String, filename: String) -> Dictionary:
	return await _request(Routes.GET_IMAGE_FILE, [product, directory, filename], [])


func _read(route: String, segments: Array[String], filters: Array = []) -> Dictionary:
	var response: Dictionary = await _request(route, segments, filters)
	if not response.ok:
		return response
	var document := Codec.parse_document(response.body.get_string_from_utf8())
	if document.ok:
		for key: String in ["error", "errorCode", "errorMessage"]:
			if document.data.get(key) != null:
				return {"ok": false, "kind": "census", "data": document.data}
	return document


func _request(route: String, segments: Array[String], filters: Array) -> Dictionary:
	if not is_inside_tree():
		return {"ok": false, "kind": "request", "message": "Add the Census client to the scene tree."}
	var encoded_segments: Array[String] = []
	for segment in segments:
		if segment.is_empty() or segment in [".", ".."]:
			return {"ok": false, "kind": "request", "message": "Invalid Census path segment."}
		encoded_segments.append(segment.uri_encode())
	var address := base_url + (route % encoded_segments)
	var arguments := PackedStringArray()
	for pair: Array in filters:
		if pair.size() != 2 or not pair[0] is String or not pair[1] is String:
			return {"ok": false, "kind": "request", "message": "Use two strings per query parameter."}
		arguments.append(pair[0].uri_encode() + "=" + pair[1].uri_encode())
	if not arguments.is_empty():
		address += "?" + "&".join(arguments)

	var request := HTTPRequest.new()
	request.timeout = 15.0
	add_child(request)
	var started := request.request(address)
	if started != OK:
		request.queue_free()
		return {"ok": false, "kind": "transport", "code": started}
	var completed: Array = await request.request_completed
	request.queue_free()
	if completed[0] != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "kind": "transport", "code": completed[0]}
	if completed[1] < 200 or completed[1] >= 300:
		return {"ok": false, "kind": "http", "code": completed[1], "body": completed[3]}
	return {"ok": true, "code": completed[1], "headers": completed[2], "body": completed[3]}


static func _first_record(response: Dictionary, key: String) -> Dictionary:
	if not response.ok:
		return response
	var rows: Variant = response.data.get(key)
	if not rows is Array:
		return {"ok": false, "kind": "invalid_document", "data": response.data}
	if rows.is_empty():
		return {"ok": true, "data": null}
	if not rows[0] is Dictionary:
		return {"ok": false, "kind": "invalid_document", "data": response.data}
	return {"ok": true, "data": rows[0]}


static func _identifier(value: Variant, fallback: String) -> String:
	if value is String:
		return value
	if value is float and value == floor(value):
		return str(int(value))
	return fallback


static func _field(value: Variant, key: String) -> Variant:
	return value.get(key) if value is Dictionary else null
