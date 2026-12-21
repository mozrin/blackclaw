extends VBoxContainer
## One level of a response at a time, with a single page scroll and in-place navigation.

signal changed(scroll_position: int, focus_index: int)
signal reference_requested(reference: Dictionary, page: Dictionary)

const BATCH_SIZE := 48
const FIELD_LABELS := {
	"dbid": "FIELD_DATABASE_ID", "secondarytradeskills": "FIELD_SECONDARY_TRADES",
	"tradeskills": "FIELD_TRADES", "stats": "FIELD_STATS", "statistics": "FIELD_STATISTICS",
	"pvp": "FIELD_PVP", "alternateadvancements": "FIELD_ALTERNATE_ADVANCEMENTS",
	"orderedalternateadvancement_list": "FIELD_ALTERNATE_ADVANCEMENTS_ORDERED",
	"equipmentslot_list": "FIELD_EQUIPMENT", "appearanceslot_list": "FIELD_APPEARANCE",
	"equipped_mount": "FIELD_EQUIPPED_MOUNT", "mount_list": "FIELD_MOUNTS",
	"equipped_familiar": "FIELD_EQUIPPED_FAMILIAR", "familiar_list": "FIELD_FAMILIARS",
	"appearance_mount": "FIELD_APPEARANCE_MOUNT", "appearance_familiar": "FIELD_APPEARANCE_FAMILIAR",
	"locationdata": "FIELD_LOCATION", "worldid": "FIELD_SERVER_ID", "world_id": "FIELD_SERVER_ID",
	"playedtime": "FIELD_PLAY_TIME", "ts": "FIELD_TIMESTAMP", "last_update": "FIELD_LAST_UPDATE",
	"type": "FIELD_PROFILE", "resists": "FIELD_RESISTANCES", "last": "FIELD_LAST_NAME",
	"first": "FIELD_FIRST_NAME", "first_lower": "FIELD_SEARCH_NAME", "displayname": "FIELD_DISPLAY_NAME",
	"character_id": "FIELD_CHARACTER_ID", "item_id": "FIELD_ITEM_ID", "id": "FIELD_PUBLIC_ID",
	"guildid": "FIELD_GUILD_ID", "level": "FIELD_LEVEL", "name": "FIELD_NAME",
	"experience": "FIELD_EXPERIENCE", "skills": "FIELD_SKILLS", "guild": "FIELD_GUILD",
	"achievements": "FIELD_ACHIEVEMENTS", "quests": "FIELD_QUESTS", "description": "FIELD_DESCRIPTION",
	"spell_list": "FIELD_SPELLS", "dungeon_list": "FIELD_DUNGEONS", "world": "FIELD_SERVER",
	"visible": "FIELD_VISIBILITY", "version": "FIELD_VERSION", "owned_mercenary_list": "FIELD_MERCENARIES",
	"bio": "FIELD_BIOGRAPHY", "collections": "FIELD_COLLECTIONS", "ascension_list": "FIELD_ASCENSION",
	"house_list": "FIELD_HOUSES", "faction_list": "FIELD_FACTIONS", "language_list": "FIELD_LANGUAGES",
	"account": "FIELD_ACCOUNT", "arena": "FIELD_ARENA", "crc": "FIELD_CHECKSUM",
	"returned": "FIELD_MATCH_COUNT", "count": "FIELD_MATCH_COUNT",
}
const FIELD_HELP := {
	"dbid": "FIELD_DATABASE_ID_HELP", "id": "FIELD_PUBLIC_ID_HELP", "ts": "FIELD_TIMESTAMP_HELP",
	"last_update": "FIELD_TIMESTAMP_HELP", "playedtime": "FIELD_PLAY_TIME_HELP",
	"crc": "FIELD_CHECKSUM_HELP", "visible": "FIELD_VISIBILITY_HELP",
}
const EQ2_ONLY := ["dbid", "ts", "last_update", "playedtime", "crc", "visible", "type", "id"]

@export var scroll: ScrollContainer

var _pages: Array[Dictionary] = []
var _rows: Array = []
var _shown := 0
var _buttons: Dictionary = {}
var _more: Button
var _eq2_character := false


func show_document(document: Dictionary, eq2_character: bool, list_key := "", unwrap := false) -> void:
	_eq2_character = eq2_character
	var metadata: Dictionary = {}
	var root := document
	if unwrap and document.get(list_key) is Array and document[list_key].size() == 1 and document[list_key][0] is Dictionary:
		root = document[list_key][0]
		metadata = document.duplicate()
		metadata.erase(list_key)
	_pages.assign([{"value": root, "metadata": metadata, "list_key": list_key}])
	_render()


func at_root() -> bool:
	return _pages.size() <= 1


func current_title() -> String:
	return "" if at_root() else _title(_pages.back().row)


func back() -> void:
	if at_root():
		return
	var child: Dictionary = _pages.pop_back()
	_render(int(child.scroll), int(child.index))


func reset_navigation() -> void:
	if not at_root():
		_pages.resize(1)
		_render()


func refresh() -> void:
	if not _pages.is_empty():
		_render(scroll.scroll_vertical)


func focus_row(index: int) -> void:
	if _buttons.has(index):
		_buttons[index].grab_focus()


func show_reference_result(page: Dictionary, document: Dictionary, message := "") -> void:
	if _pages.is_empty() or not is_same(_pages.back(), page):
		return
	page.value = document
	page.message = message
	_render(0, -1, false)


func _render(position := 0, focus_index := -1, notify := true) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_rows.clear()
	_buttons.clear()
	_more = null
	_shown = 0
	var page: Dictionary = _pages.back()
	var message: String = page.get("message", "")
	if not message.is_empty():
		add_child(_label(tr(message), "RecordHint"))
	var value: Variant = page.value
	if value is Dictionary:
		for key: String in value:
			_rows.append(_describe(key, value[key], page.get("list_key", "") == key, _pages.size() == 1))
	elif value is Array:
		for index: int in value.size():
			_rows.append({"label": "LIST_ENTRY", "number": index + 1, "value": value[index], "help": ""})
	if not page.get("metadata", {}).is_empty():
		_rows.append({"label": "RESPONSE_INFORMATION", "value": page.metadata, "help": ""})
	_append_rows()
	while focus_index >= _shown and _shown < _rows.size():
		_append_rows()
	if notify:
		changed.emit(position, focus_index)


func _describe(key: String, value: Variant, record_list: bool, root_field: bool) -> Dictionary:
	if record_list:
		return {"label": "MATCHING_RECORDS", "value": value, "help": ""}
	if _eq2_character and key == "last_killer" and _pages.back().get("row", {}).get("key") == "pvp":
		if not (value is Dictionary or value is Array):
			return _last_killer_row(value)
	var label_key: String = FIELD_LABELS.get(key, "")
	var help_key: String = FIELD_HELP.get(key, "")
	if key in EQ2_ONLY and not (_eq2_character and root_field):
		label_key = "" if key != "id" else "FIELD_PUBLIC_ID"
		help_key = ""
	return {
		"key": key, "label": label_key, "raw_title": key.replace("_", " ").capitalize(),
		"value": value,
		"help": tr("UNKNOWN_FIELD_HELP") % key if label_key.is_empty() else ("" if help_key.is_empty() else tr(help_key)),
	}


func _last_killer_row(value: Variant) -> Dictionary:
	var character: Dictionary = _pages[_pages.size() - 2].value
	var location: Variant = character.get("locationdata")
	var world: Variant = location.get("worldid") if location is Dictionary else null
	var database_id := "" if value == null else _value_text(value)
	var unrecorded := database_id in ["", "-1", "0", "4294967295"]
	return {
		"label": "FIELD_LAST_KILLER", "value": value, "help": "",
		"value_label": "STATUS_NO_LAST_KILLER" if unrecorded else "",
		"reference": {
			"database_id": database_id, "unrecorded": unrecorded,
			"world_id": _value_text(world), "source_id": _value_text(character.get("id")),
		},
	}


func _title(row: Dictionary) -> String:
	if String(row.label).is_empty():
		return row.raw_title
	var title := tr(row.label)
	return title % row.number if row.has("number") else title


func _append_rows() -> void:
	if is_instance_valid(_more):
		remove_child(_more)
		_more.queue_free()
		_more = null
	var end := mini(_shown + BATCH_SIZE, _rows.size())
	for index: int in range(_shown, end):
		_add_row(_rows[index], index)
	_shown = end
	if _shown < _rows.size():
		_more = Button.new()
		_more.text = tr("MORE_FIELDS")
		_more.custom_minimum_size.y = 48
		_more.pressed.connect(_show_more)
		add_child(_more)


func _show_more() -> void:
	var first := _shown
	_append_rows()
	focus_row(first)


func _add_row(row: Dictionary, index: int) -> void:
	var value: Variant = row.value
	var group := value is Dictionary or value is Array
	var has_reference := row.has("reference")
	var opens: bool = has_reference or (group and not value.is_empty())
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 3)
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(_label(_title(row), "RecordField"))
	if not opens or has_reference:
		var value_label: String = row.get("value_label", "")
		var detail_text := _value_text(value) if value_label.is_empty() else tr(value_label)
		var detail := _label(detail_text, "RecordHint" if group else "RecordValue")
		detail.text_direction = Control.TEXT_DIRECTION_AUTO
		labels.add_child(detail)
	if not String(row.help).is_empty():
		labels.add_child(_label(row.help, "RecordHint"))

	var section := PanelContainer.new()
	section.theme_type_variation = &"RecordValuePanel"
	section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not opens:
		add_child(section)
		section.add_child(labels)
		return

	var clickable := MarginContainer.new()
	clickable.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clickable)
	section.theme_type_variation = &"RecordLinkPanel"
	clickable.add_child(section)
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	section.add_child(content)
	content.add_child(labels)
	var arrow := _label("‹" if is_layout_rtl() else "›", "RecordArrow")
	arrow.autowrap_mode = TextServer.AUTOWRAP_OFF
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(arrow)
	var button := Button.new()
	button.theme_type_variation = &"RecordLink"
	button.custom_minimum_size.y = 52
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.accessibility_name = "%s. %s" % [_title(row), tr("VIEW_DETAILS")]
	button.accessibility_description = row.help
	button.pressed.connect(_open.bind(row, index))
	clickable.add_child(button)
	_buttons[index] = button


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _value_text(value: Variant) -> String:
	if value is Dictionary or value is Array:
		return tr("NOTHING_LISTED") if value.is_empty() else tr("VIEW_DETAILS")
	if value == null:
		return tr("NO_VALUE")
	if value is bool:
		return tr("YES" if value else "NO")
	if value is String:
		return tr("EMPTY_TEXT") if value.is_empty() else value
	if value is float and value == floorf(value) and value > -9007199254740992.0 and value < 9007199254740992.0:
		return str(int(value))
	return JSON.stringify(value)


func _open(row: Dictionary, index: int) -> void:
	var page := {"value": row.value, "row": row, "scroll": scroll.scroll_vertical, "index": index}
	var reference: Dictionary = row.get("reference", {})
	if not reference.is_empty():
		page.value = {}
		page.message = "STATUS_NO_LAST_KILLER" if reference.unrecorded else "STATUS_QUERYING"
	_pages.append(page)
	_render()
	if not reference.is_empty() and not reference.unrecorded:
		reference_requested.emit(reference, page)
