extends RefCounted
## Presents equipment slots supplied by an EverQuest II character record.

const EQUIPPED := "equipmentslot_list"
const APPEARANCE := "appearanceslot_list"
const SLOT_ORDER := [
	"primary", "secondary", "ranged", "ammo",
	"head", "chest", "shoulders", "forearms", "hands", "legs", "feet", "cloak",
	"ears", "ears2", "left_ring", "right_ring", "left_wrist", "right_wrist", "neck", "waist", "activate1", "activate2",
]
const SLOT_SIDES := {
	"ears": "EQUIPMENT_LEFT", "left_ring": "EQUIPMENT_LEFT", "left_wrist": "EQUIPMENT_LEFT",
	"ears2": "EQUIPMENT_RIGHT", "right_ring": "EQUIPMENT_RIGHT", "right_wrist": "EQUIPMENT_RIGHT",
}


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
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.theme_type_variation = &"EquipmentTile"
	button.clip_contents = true
	var occupied := not item(slot).is_empty()
	var glyph := _label("◆" if occupied else "◇", &"EquipmentGlyph")
	button.add_child(glyph)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	glyph.offset_top = 5.0
	glyph.offset_bottom = 31.0

	var caption := _label(_tile_name(button, slot, paired_slot, "\n"), &"EquipmentSlot")
	caption.name = "SlotCaption"
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD
	button.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_left = 3.0
	caption.offset_right = -3.0
	caption.offset_top = 31.0
	caption.offset_bottom = -3.0
	caption.resized.connect(_fit_caption.bind(caption))
	_fit_caption(caption)
	describe_tile(button, slot, preview, paired_slot)
	if occupied:
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(activate)
	else:
		button.disabled = true
	return button


static func describe_tile(button: Button, slot: Dictionary, preview: Dictionary, paired_slot: Dictionary = {}) -> void:
	var name := _tile_name(button, slot, paired_slot, " · ")
	var record := item(slot)
	var description := String(preview.get("displayname", record.get("displayname", "")))
	if record.is_empty():
		description = button.tr("NOTHING_LISTED")
	elif description.is_empty():
		description = button.tr("VIEW_DETAILS")
	button.accessibility_name = name
	button.accessibility_description = description
	button.tooltip_text = "%s\n%s" % [name, description]


static func qualified_slot_name(translator: Node, slot: Dictionary, separator := " · ") -> String:
	var name := slot_name(slot)
	var side_key: String = SLOT_SIDES.get(slot.get("name"), "")
	return name if side_key.is_empty() else name + separator + translator.tr(side_key)


static func _tile_name(translator: Node, slot: Dictionary, paired_slot: Dictionary, separator: String) -> String:
	var name := qualified_slot_name(translator, slot, separator)
	return name if paired_slot.is_empty() else "%s + %s" % [name, slot_name(paired_slot)]


static func _fit_caption(label: Label) -> void:
	if label.size.x <= 0.0:
		return
	var font := label.get_theme_font("font")
	var widest := 0.0
	const FONT_SIZE := 14
	for word: String in label.text.replace("\n", " ").split(" ", false):
		widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	var font_size := FONT_SIZE
	if widest > label.size.x:
		font_size = maxi(10, floori(FONT_SIZE * label.size.x / widest))
	label.add_theme_font_size_override("font_size", font_size)


static func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = variation
	label.text = text
	label.text_direction = Control.TEXT_DIRECTION_AUTO
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _order(slot: Dictionary) -> int:
	var position := SLOT_ORDER.find(slot.get("name", ""))
	return position if position >= 0 else SLOT_ORDER.size() + int(slot.get("id", 0))
