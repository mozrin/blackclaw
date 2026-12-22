extends RefCounted
## Presents equipment slots supplied by an EverQuest II character record.

const EQUIPPED := "equipmentslot_list"
const APPEARANCE := "appearanceslot_list"
const SLOT_ORDER := [
	"head", "chest", "shoulders", "forearms", "hands", "legs", "feet", "cloak",
	"primary", "secondary", "ranged", "ammo", "neck", "ears", "ears2",
	"left_ring", "right_ring", "left_wrist", "right_wrist", "waist", "activate1", "activate2",
]


static func slots(record: Dictionary, key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var entries: Variant = record.get(key)
	if entries is Array:
		for entry: Variant in entries:
			if entry is Dictionary and not slot_name(entry).is_empty():
				result.append(entry)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a) < _order(b))
	return result


static func item(slot: Dictionary) -> Dictionary:
	var value: Variant = slot.get("item")
	return value if value is Dictionary else {}


static func slot_name(slot: Dictionary) -> String:
	for field: String in ["displayname", "name", "id"]:
		var value: Variant = slot.get(field)
		if value is String and not value.strip_edges().is_empty():
			return value
		if value is int:
			return str(value)
	return ""


static func world(record: Dictionary) -> String:
	var location: Variant = record.get("locationdata")
	var value: Variant = location.get("world") if location is Dictionary else null
	return value if value is String else ""


static func hand_indices(entries: Array[Dictionary]) -> Vector2i:
	var hands := Vector2i(-1, -1)
	for index: int in entries.size():
		match entries[index].get("name"):
			"primary": hands.x = index
			"secondary": hands.y = index
	return hands


static func is_two_handed(record: Dictionary) -> bool:
	var type_info: Variant = record.get("typeinfo")
	return type_info is Dictionary and type_info.get("wieldstyle") == "Two-Handed"


static func tile(slot: Dictionary, preview: Dictionary, activate: Callable, paired_slot: Dictionary = {}) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = 80
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.theme_type_variation = &"EquipmentTile"
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 2
	content.offset_right = -2
	var occupied := not item(slot).is_empty()
	content.add_child(_label("◆" if occupied else "◇", "EquipmentGlyph"))
	content.add_child(_label(_tile_name(slot, paired_slot), "EquipmentSlot"))
	describe_tile(button, slot, preview, paired_slot)
	if occupied:
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(activate)
	else:
		button.disabled = true
	return button


static func describe_tile(button: Button, slot: Dictionary, preview: Dictionary, paired_slot: Dictionary = {}) -> void:
	var name := _tile_name(slot, paired_slot)
	var record := item(slot)
	var description := String(preview.get("displayname", record.get("displayname", "")))
	if record.is_empty():
		description = button.tr("NOTHING_LISTED")
	elif description.is_empty():
		description = button.tr("VIEW_DETAILS")
	button.accessibility_name = name
	button.accessibility_description = description
	button.tooltip_text = "%s\n%s" % [name, description]


static func _tile_name(slot: Dictionary, paired_slot: Dictionary) -> String:
	var name := slot_name(slot)
	return name if paired_slot.is_empty() else "%s + %s" % [name, slot_name(paired_slot)]


static func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = variation
	label.text = text
	label.text_direction = Control.TEXT_DIRECTION_AUTO
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _order(slot: Dictionary) -> int:
	var position := SLOT_ORDER.find(slot.get("name", ""))
	return position if position >= 0 else SLOT_ORDER.size() + int(slot.get("id", 0))
