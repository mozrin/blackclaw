extends RefCounted
## Decodes JSON while retaining integer identifiers outside the exact float range.

const MAX_SAFE_INTEGER := "9007199254740991"
const JSON_TOKEN := '"(?:[^"\\\\]|\\\\.)*"|-?(?:0|[1-9][0-9]*)(?:\\.[0-9]+)?(?:[eE][+-]?[0-9]+)?'


static func parse_document(text: String) -> Dictionary:
	var regex := RegEx.create_from_string(JSON_TOKEN)
	var pieces := PackedStringArray()
	var position := 0
	for token in regex.search_all(text):
		var value := token.get_string()
		if value.begins_with('"') or value.contains(".") or value.contains("e") or value.contains("E"):
			continue
		var digits := value.trim_prefix("-")
		if digits.length() < 16 or (digits.length() == 16 and digits <= MAX_SAFE_INTEGER):
			continue
		pieces.append(text.substr(position, token.get_start() - position))
		pieces.append('"' + value + '"')
		position = token.get_end()
	pieces.append(text.substr(position))
	var parser := JSON.new()
	if parser.parse("".join(pieces)) != OK or not parser.data is Dictionary:
		return {"ok": false, "kind": "invalid_document"}
	_freeze(parser.data)
	return {"ok": true, "data": parser.data}


static func _freeze(value: Variant) -> void:
	if value is Dictionary:
		for child in value.values():
			_freeze(child)
		value.make_read_only()
	elif value is Array:
		for child in value:
			_freeze(child)
		value.make_read_only()
