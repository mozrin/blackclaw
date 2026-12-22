extends VBoxContainer
## One level of a response at a time, with a single page scroll and in-place navigation.

signal changed(scroll_position: int, focus_index: int)
signal character_drawer_requested(stats: bool, source: Control)

const BrowserTheme := preload("../browser_theme/browser_theme.gd")
const Equipment := preload("../character_equipment/character_equipment.gd")
const EquipmentGrid := preload("../character_equipment/equipment_grid.gd")
const BATCH_SIZE := 48
const PROFILE_FIELDS := [
	Equipment.EQUIPPED, Equipment.APPEARANCE, "stats", "alternateadvancements", "pvp",
	"statistics", "skills", "guild", "spell_list", "mount_list", "familiar_list", "bio",
]
const FIELD_LABELS := {
	"dbid": "FIELD_DATABASE_ID", "secondarytradeskills": "FIELD_SECONDARY_TRADES",
	"tradeskills": "FIELD_TRADES", "stats": "FIELD_STATS", "statistics": "FIELD_STATISTICS",
	"pvp": "FIELD_PVP", "alternateadvancements": "FIELD_ALTERNATE_ADVANCEMENTS",
	"alternateadvancement_list": "FIELD_ALTERNATE_ADVANCEMENTS",
	"orderedalternateadvancement_list": "FIELD_ALTERNATE_ADVANCEMENTS_ORDERED",
	"tier": "FIELD_TIER", "treeID": "FIELD_ADVANCEMENT_TREE_ID", "treeid": "FIELD_ADVANCEMENT_TREE_ID",
	"nodeid": "FIELD_ADVANCEMENT_ID", "order": "FIELD_ORDER", "profilename": "FIELD_PROFILE_NAME",
	"availablepoints": "FIELD_AVAILABLE_POINTS", "spentpoints": "FIELD_SPENT_POINTS",
	"warderpoints": "FIELD_WARDER_POINTS", "tsavailablepoints": "FIELD_CRAFTING_POINTS_AVAILABLE",
	"tsspentpoints": "FIELD_CRAFTING_POINTS_SPENT", "focusavailablepoints": "FIELD_FOCUS_POINTS_AVAILABLE",
	"focusspentpoints": "FIELD_FOCUS_POINTS_SPENT", "prestigeavailablepoints": "FIELD_PRESTIGE_POINTS_AVAILABLE",
	"prestigespentpoints": "FIELD_PRESTIGE_POINTS_SPENT",
	"tsprestigeavailablepoints": "FIELD_CRAFTING_PRESTIGE_POINTS_AVAILABLE",
	"tsprestigespentpoints": "FIELD_CRAFTING_PRESTIGE_POINTS_SPENT",
	"wardrobeslot_list": "FIELD_WARDROBE", "warder_list": "FIELD_WARDERS",
	"equipmentslot_list": "FIELD_EQUIPMENT", "appearanceslot_list": "FIELD_APPEARANCE",
	"equipped_mount": "FIELD_EQUIPPED_MOUNT", "mount_list": "FIELD_MOUNTS",
	"equipped_familiar": "FIELD_EQUIPPED_FAMILIAR", "familiar_list": "FIELD_FAMILIARS",
	"appearance_mount": "FIELD_APPEARANCE_MOUNT", "appearance_familiar": "FIELD_APPEARANCE_FAMILIAR",
	"locationdata": "FIELD_LOCATION", "worldid": "FIELD_SERVER_ID", "world_id": "FIELD_SERVER_ID",
	"playedtime": "FIELD_PLAY_TIME", "ts": "FIELD_TIMESTAMP", "last_update": "FIELD_LAST_UPDATE",
	"type": "FIELD_PROFILE", "resists": "FIELD_RESISTANCES", "last": "FIELD_LAST_NAME",
	"first": "FIELD_FIRST_NAME", "first_lower": "FIELD_SEARCH_NAME", "displayname": "FIELD_DISPLAY_NAME",
	"character_id": "FIELD_CHARACTER_ID", "item_id": "FIELD_ITEM_ID", "id": "FIELD_PUBLIC_ID",
	"leveltouse": "FIELD_LEVEL",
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
const ITEM_FIELDS := ["leveltouse", "itemlevel", "tier", "description", "modifiers", "flags", "setbonus_list"]
const EQ2_ONLY := ["dbid", "ts", "last_update", "playedtime", "crc", "visible", "type", "id"]

@export var scroll: ScrollContainer

var resolve_reference: Callable
var resolve_advancement_names: Callable
var resolve_equipment_previews: Callable
var resolve_equipment_item: Callable

var _pages: Array[Dictionary] = []
var _rows: Array = []
var _shown := 0
var _buttons: Dictionary = {}
var _more: Button
var _eq2_character := false
var _character_profile := false


func show_document(
	document: Dictionary, eq2_character: bool, list_key := "", unwrap := false, profile := false
) -> void:
	_eq2_character = eq2_character
	_character_profile = profile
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


func on_equipment_grid() -> bool:
	return not _pages.is_empty() and _pages.back().has("equipment_key")


func in_equipment() -> bool:
	return on_equipment_grid() or (not _pages.is_empty() and _pages.back().has("equipment_slot"))


func equipment_owner() -> Dictionary:
	return _pages.back().get("equipment_owner", {})


func character_sections() -> Array[Dictionary]:
	var sections: Array[Dictionary] = [{"key": "", "title": tr("FIELD_PROFILE")}]
	for row: Dictionary in _profile_rows(_pages.front().value):
		if row.get("key") != "stats":
			sections.append({"key": row.get("key", "raw"), "title": _title(row)})
	return sections


func open_character_section(key: String) -> void:
	if key == Equipment.EQUIPPED and on_equipment_grid() and _pages.back().equipment_key == key:
		return
	if not at_root():
		var position: int = _pages[1].scroll
		_pages.resize(1)
		_render(position)
	if key.is_empty():
		return
	for index: int in _rows.size():
		var row: Dictionary = _rows[index]
		if row.get("key", "raw") == key:
			_open(row, index)
			return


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
		var focused := get_viewport().gui_get_focus_owner()
		var index: int = _buttons.find_key(focused) if focused in _buttons.values() else -1
		_render(scroll.scroll_vertical, index)


func focus_row(index: int) -> void:
	if _buttons.has(index):
		_buttons[index].grab_focus()


func _render(position := 0, focus_index := -1) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_rows.clear()
	_buttons.clear()
	_more = null
	_shown = 0
	var page: Dictionary = _pages.back()
	if on_equipment_grid():
		_render_equipment(page)
		changed.emit(position, focus_index)
		return
	if _character_profile and at_root():
		_render_profile(page.value)
		_append_rows()
		changed.emit(position, focus_index)
		return
	if page.has("equipment_slot"):
		var selection: Dictionary = page.equipment_slot
		_rows.append({
			"key": "displayname", "label": "EQUIPMENT_SLOT", "value": Equipment.qualified_slot_name(self, selection), "help": "",
		})
		if page.get("item_loading", false):
			add_child(_label(tr("STATUS_QUERYING"), "RecordHint"))
	var page_key: String = page.get("row", {}).get("key", "")
	var value: Variant = page.value
	if value is Dictionary:
		if not page_key.is_empty():
			_rows.append({"label": "CENSUS_FIELD_KEY", "value": page_key, "help": ""})
		var keys: Array = value.keys()
		if page.has("equipment_slot"):
			keys = ITEM_FIELDS.filter(func(key: String) -> bool: return value.has(key))
			for key: String in value:
				if key != "displayname" and key not in ITEM_FIELDS:
					keys.append(key)
		for key: String in keys:
			_rows.append(_describe(key, value[key], page.get("list_key", "") == key, _pages.size() == 1))
	elif value is Array:
		if not page_key.is_empty():
			add_child(_label(_key_caption(page_key), "RecordKey"))
		var advancement_names: Dictionary = page.get("advancement_names", {})
		for index: int in value.size():
			var entry: Variant = value[index]
			var row := {"label": "LIST_ENTRY", "number": index + 1, "value": entry, "help": ""}
			if page_key == "alternateadvancement_list" and entry is Dictionary:
				row.label = "FIELD_ADVANCEMENT_ENTRY"
				row.number = _value_text(entry.get("id"))
				var tree_names: Dictionary = advancement_names.get(_value_text(entry.get("treeID")), {})
				row.entry_name = tree_names.get(row.number, "")
			_rows.append(row)
	if not page.get("metadata", {}).is_empty():
		_rows.append({"label": "RESPONSE_INFORMATION", "value": page.metadata, "help": ""})
	_append_rows()
	while focus_index >= _shown and _shown < _rows.size():
		_append_rows()
	changed.emit(position, focus_index)


func _render_profile(record: Dictionary) -> void:
	var vitals := HBoxContainer.new()
	vitals.add_theme_constant_override("separation", 8)
	var stats: Variant = record.get("stats")
	if stats is Dictionary:
		for key: String in ["health", "power"]:
			var group: Variant = stats.get(key)
			var maximum: Variant = group.get("max") if group is Dictionary else null
			if maximum is int or maximum is float:
				var tile := PanelContainer.new()
				tile.theme_type_variation = &"RecordValuePanel"
				tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var stack := VBoxContainer.new()
				tile.add_child(stack)
				var label := "CHARACTER_MAX_HEALTH" if key == "health" else "CHARACTER_MAX_POWER"
				stack.add_child(_label(tr(label), "RecordHint"))
				stack.add_child(_label(_value_text(maximum), "RecordValue"))
				vitals.add_child(tile)
	if vitals.get_child_count() > 0:
		add_child(vitals)
	else:
		vitals.free()
	var drawers := HBoxContainer.new()
	drawers.add_theme_constant_override("separation", 8)
	drawers.add_child(_drawer_button(false, false))
	drawers.add_child(_drawer_button(true, false))
	add_child(drawers)
	_rows = _profile_rows(record)


func _profile_rows(record: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var has_equipment := not Equipment.slots(record, Equipment.EQUIPPED).is_empty()
	for key: String in PROFILE_FIELDS:
		if key == "stats" or (key == Equipment.APPEARANCE and has_equipment) or not _has_data(record.get(key)):
			continue
		rows.append(_describe(key, record[key], false, true))
	rows.append({"label": "CHARACTER_RAW_DATA", "value": record, "help": "", "raw": true})
	return rows


func _render_equipment(page: Dictionary) -> void:
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	var owner: Dictionary = page.equipment_owner
	if _character_profile and is_same(owner, _pages.front().value):
		tabs.add_child(_drawer_button(false, true))
	for key: String in [Equipment.EQUIPPED, Equipment.APPEARANCE]:
		var tab := _equipment_tab(key, key == page.equipment_key)
		tabs.add_child(tab)
		_buttons[-2 if key == Equipment.EQUIPPED else -3] = tab
	tabs.add_child(_drawer_button(true, true))
	var slots := Equipment.slots(owner, page.equipment_key)
	if slots.is_empty():
		add_child(_label(tr("NOTHING_LISTED"), "RecordHint"))
		return
	var previews: Dictionary = page.get("previews", {})
	var hands := Equipment.hand_indices(slots)
	var paired := hands.x >= 0 and hands.y >= 0
	var joined := paired and _joined_hands(slots, hands, previews)
	page.joined_hands = joined
	var grid := EquipmentGrid.new()
	add_child(grid)
	for index: int in slots.size():
		if joined and index == hands.y:
			continue
		var slot := slots[index]
		var preview: Dictionary = previews.get(_value_text(Equipment.item(slot).get("id")), {})
		var pair: Dictionary = slots[hands.y] if joined and index == hands.x else {}
		var button := Equipment.tile(slot, preview, _open_equipment_item.bind(slot, index), pair)
		grid.add_tile(button, not pair.is_empty())
		_buttons[index] = button


func _equipment_tab(key: String, selected: bool) -> Button:
	var tab := Button.new()
	tab.name = "Equipped" if key == Equipment.EQUIPPED else "Appearance"
	tab.custom_minimum_size.y = 48
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.toggle_mode = true
	tab.set_pressed_no_signal(selected)
	tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tab.pressed.connect(_select_equipment_set.bind(key))
	var title := tr("EQUIPMENT_EQUIPPED" if key == Equipment.EQUIPPED else "EQUIPMENT_APPEARANCE")
	tab.accessibility_name = title
	var label := _label(title, &"Label")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	if selected:
		tab.theme_type_variation = &"PrimaryAction"
		label.add_theme_color_override("font_color", BrowserTheme.INK)
	tab.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 4
	label.offset_right = -4
	label.offset_top = 4
	label.offset_bottom = -4
	label.minimum_size_changed.connect(func() -> void:
		tab.custom_minimum_size.y = maxf(48.0, label.get_minimum_size().y + 8.0)
	)
	return tab


func _drawer_button(stats: bool, compact: bool) -> Button:
	var button := Button.new()
	button.name = "CharacterStats" if stats else "CharacterSections"
	var title := tr("FIELD_STATS" if stats else "FIELD_PROFILE")
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if compact:
		button.icon = BrowserTheme.drawer_icon(stats)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		button.text = title
	button.accessibility_name = title
	button.tooltip_text = title
	button.custom_minimum_size = Vector2(44.0 if compact else 0.0, 48.0)
	button.size_flags_horizontal = Control.SIZE_FILL if compact else Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(func() -> void: character_drawer_requested.emit(stats, button))
	return button


func _joined_hands(slots: Array[Dictionary], hands: Vector2i, previews: Dictionary) -> bool:
	var primary := Equipment.item(slots[hands.x])
	var secondary := Equipment.item(slots[hands.y])
	var identifier := _value_text(primary.get("id"))
	if not secondary.is_empty() and (not identifier.is_valid_int() or _value_text(secondary.get("id")) != identifier):
		return false
	return Equipment.is_two_handed(primary) or Equipment.is_two_handed(previews.get(identifier, {}))


func _select_equipment_set(key: String) -> void:
	var page: Dictionary = _pages.back()
	page.equipment_key = key
	_render()
	focus_row(-2 if key == Equipment.EQUIPPED else -3)


func _load_equipment_previews(page: Dictionary) -> void:
	if not resolve_equipment_previews.is_valid():
		return
	page.previews = await resolve_equipment_previews.call(page.equipment_owner)
	if _pages.is_empty() or not is_same(_pages.back(), page) or not is_visible_in_tree():
		return
	var slots := Equipment.slots(page.equipment_owner, page.equipment_key)
	var hands := Equipment.hand_indices(slots)
	var joined := hands.x >= 0 and hands.y >= 0 and _joined_hands(slots, hands, page.previews)
	if joined != page.get("joined_hands", false):
		var focused := get_viewport().gui_get_focus_owner()
		var focus_index: int = _buttons.find_key(focused) if focused in _buttons.values() else -1
		_render(scroll.scroll_vertical, hands.x if joined and focus_index == hands.y else focus_index)
		if focus_index < -1:
			focus_row(focus_index)
		return
	for index: int in slots.size():
		if not _buttons.has(index):
			continue
		var slot := slots[index]
		var preview: Dictionary = page.previews.get(_value_text(Equipment.item(slot).get("id")), {})
		var pair: Dictionary = slots[hands.y] if joined and index == hands.x else {}
		Equipment.describe_tile(_buttons[index], slot, preview, pair)


func _open_equipment_item(slot: Dictionary, index: int) -> void:
	var item := Equipment.item(slot)
	var identifier := _value_text(item.get("id"))
	var parent: Dictionary = _pages.back()
	var preview: Dictionary = parent.get("previews", {}).get(identifier, {})
	var title: String = preview.get("displayname", item.get("displayname", Equipment.qualified_slot_name(self, slot)))
	var lookup := identifier.is_valid_int() and resolve_equipment_item.is_valid()
	var page := {
		"value": item, "row": {"title": title}, "scroll": scroll.scroll_vertical, "index": index,
		"equipment_slot": slot, "equipment_owner": parent.equipment_owner, "item_loading": lookup,
	}
	_pages.append(page)
	_render()
	if not lookup:
		return
	var record: Dictionary = await resolve_equipment_item.call(identifier)
	page.item_loading = false
	if not record.is_empty():
		page.value = record
		page.row.title = record.get("displayname", title)
	if not _pages.is_empty() and is_same(_pages.back(), page):
		var focused := get_viewport().gui_get_focus_owner()
		var index_after_lookup: int = _buttons.find_key(focused) if focused in _buttons.values() else -1
		_render(scroll.scroll_vertical, index_after_lookup)


func _describe(key: String, value: Variant, record_list: bool, root_field: bool) -> Dictionary:
	if record_list:
		return {"key": key, "label": "MATCHING_RECORDS", "value": value, "help": ""}
	if _eq2_character and key == "last_killer" and _pages.back().get("row", {}).get("key") == "pvp":
		if not (value is Dictionary or value is Array):
			return _last_killer_row(value)
	var label_key: String = FIELD_LABELS.get(key, "")
	var help_key: String = FIELD_HELP.get(key, "")
	if key in EQ2_ONLY and not (_eq2_character and root_field):
		label_key = "" if key != "id" else "FIELD_PUBLIC_ID"
		help_key = ""
	if key == "id" and _pages.back().get("row", {}).get("label") == "FIELD_ADVANCEMENT_ENTRY":
		label_key = "FIELD_ADVANCEMENT_ID"
	return {
		"key": key, "label": label_key, "raw_title": key.replace("_", " ").capitalize(),
		"value": value,
		"help": "" if help_key.is_empty() else tr(help_key),
	}


func _last_killer_row(value: Variant) -> Dictionary:
	var character: Dictionary = _pages[_pages.size() - 2].value
	var location: Variant = character.get("locationdata")
	var world: Variant = location.get("worldid") if location is Dictionary else null
	var database_id := _value_text(value) if _has_data(value) else ""
	var unrecorded := database_id in ["", "-1", "0", "4294967295"]
	return {
		"key": "last_killer", "label": "FIELD_LAST_KILLER", "value": value, "help": "",
		"value_label": "STATUS_NO_LAST_KILLER" if unrecorded else "",
		"reference": {
			"database_id": database_id, "unrecorded": unrecorded,
			"world_id": _value_text(world), "source_id": _value_text(character.get("id")),
		},
	}


func _title(row: Dictionary) -> String:
	if row.has("title"):
		return row.title
	if row.has("number"):
		var entry_name: String = row.get("entry_name", "")
		if entry_name.is_empty() and row.value is Dictionary:
			entry_name = _english_record_name(row.value)
		return tr(row.label) % row.number if entry_name.is_empty() else entry_name
	if String(row.label).is_empty():
		if TranslationServer.get_locale().get_slice("_", 0) == "en":
			return row.raw_title
		if row.value is Array:
			return tr("ARRAY")
		return tr("OBJECT") if row.value is Dictionary else tr("FIELD")
	return tr(row.label)


func _english_record_name(record: Dictionary) -> String:
	for key in ["profilename", "displayname", "display_name", "name"]:
		var entry: Variant = record.get(key)
		if entry is Dictionary:
			entry = entry.get("en", entry.get("first", ""))
		if entry is String and not entry.strip_edges().is_empty():
			return entry
	return ""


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
	var reference: Dictionary = row.get("reference", {})
	var has_reference := not reference.is_empty()
	var can_select := group or has_reference
	var message: String = _pages.back().get("reference_messages", {}).get(index, "")
	var opens: bool = (group and _has_data(value)) or (
		has_reference and not reference.unrecorded and message != "STATUS_LINKED_CHARACTER_UNAVAILABLE"
	)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 3)
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(_label(_title(row), "RecordField"))
	if not opens or has_reference:
		var value_label: String = row.get("value_label", "")
		var detail_text := _value_text(value) if value_label.is_empty() else tr(value_label)
		if group and not opens:
			detail_text = tr("NOTHING_LISTED")
		var detail := _label(detail_text, "RecordHint" if group else "RecordValue")
		detail.text_direction = Control.TEXT_DIRECTION_AUTO
		labels.add_child(detail)
	if not String(row.help).is_empty():
		labels.add_child(_label(row.help, "RecordHint"))
	if not message.is_empty():
		labels.add_child(_label(tr(message), "RecordHint"))
	var source_key: String = row.get("key", "")
	if not source_key.is_empty() and (not value is Dictionary or not opens):
		labels.add_child(_label(_key_caption(source_key), "RecordKey"))

	var section := PanelContainer.new()
	section.theme_type_variation = &"RecordValuePanel"
	section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not can_select:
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
	if opens:
		var arrow := _label("‹" if is_layout_rtl() else "›", "RecordArrow")
		arrow.autowrap_mode = TextServer.AUTOWRAP_OFF
		arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		content.add_child(arrow)
	var button := Button.new()
	button.theme_type_variation = &"RecordLink"
	button.custom_minimum_size.y = 52
	button.accessibility_name = _title(row)
	if opens:
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.accessibility_name += ". " + tr("VIEW_DETAILS")
	var description_key: String = row.get("value_label", "") if message.is_empty() else message
	button.accessibility_description = row.help if description_key.is_empty() else tr(description_key)
	if not source_key.is_empty():
		button.accessibility_description += " " + _key_caption(source_key)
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


func _key_caption(key: String) -> String:
	return "%s · %s" % [tr("CENSUS_FIELD_KEY"), key]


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


func _has_data(value: Variant) -> bool:
	if value is Dictionary or value is Array:
		var entries: Array = value.values() if value is Dictionary else value
		for entry: Variant in entries:
			if _has_data(entry):
				return true
		return false
	if value is String:
		return not value.strip_edges().is_empty()
	return value != null


func _open(row: Dictionary, index: int) -> void:
	focus_row(index)
	var value: Variant = row.value
	var reference: Dictionary = row.get("reference", {})
	if reference.is_empty() and not _has_data(value):
		return
	if not reference.is_empty():
		var origin: Dictionary = _pages.back()
		var messages: Dictionary = origin.get("reference_messages", {})
		if reference.unrecorded or not resolve_reference.is_valid() or (
			messages.get(index, "") in ["STATUS_QUERYING", "STATUS_LINKED_CHARACTER_UNAVAILABLE"]
		):
			return
		origin.reference_messages = messages
		messages[index] = "STATUS_QUERYING"
		var result: Dictionary = await resolve_reference.call(reference)
		messages.erase(index)
		if _pages.is_empty() or not is_same(_pages.back(), origin) or not is_visible_in_tree():
			return
		if not _has_data(result.get("document")):
			messages[index] = result.get("message", "STATUS_LINKED_CHARACTER_UNAVAILABLE")
			_render(scroll.scroll_vertical, index)
			return
		value = result.document
	var page := {"value": value, "row": row, "scroll": scroll.scroll_vertical, "index": index}
	page.raw = row.get("raw", false) or _pages.back().get("raw", false)
	var key: String = row.get("key", "")
	if _eq2_character and not page.raw and key in [Equipment.EQUIPPED, Equipment.APPEARANCE] and value is Array:
		var record: Variant = _pages.back().value
		if record is Dictionary and not Equipment.slots(record, key).is_empty():
			page.equipment_owner = record
			page.equipment_key = key
	_pages.append(page)
	_render()
	if page.has("equipment_key"):
		_load_equipment_previews(page)
		return
	if _eq2_character and row.get("key") == "alternateadvancement_list" and value is Array and resolve_advancement_names.is_valid():
		page.advancement_names = await resolve_advancement_names.call(value)
		if not _pages.is_empty() and is_same(_pages.back(), page) and is_visible_in_tree():
			var focused := get_viewport().gui_get_focus_owner()
			var focus_index: int = _buttons.find_key(focused) if focused in _buttons.values() else -1
			_render(scroll.scroll_vertical, focus_index)
