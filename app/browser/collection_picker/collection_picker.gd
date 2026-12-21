extends VBoxContainer
## Lets players browse related Census collections and choose one exact name.

signal collection_chosen(name: String)
signal level_changed(position: int)

const INFO_ICON := preload("res://browser/browser_theme/info.png")
const FAMILY_LABELS := {
	"character": "COLLECTION_CHARACTERS",
	"item": "COLLECTION_ITEMS",
	"tournament": "COLLECTION_TOURNAMENTS",
	"faction": "FIELD_FACTIONS",
	"alternateadvancement": "FIELD_ALTERNATE_ADVANCEMENTS",
	"achievement": "FIELD_ACHIEVEMENTS",
	"guild": "FIELD_GUILD",
	"quest": "FIELD_QUESTS",
	"spell": "FIELD_SPELLS",
	"world": "FIELD_SERVER",
}
# EverQuest II also exposes older compound names without separators.
const LEGACY_PATHS := {
	"charactermisc": "character_misc",
	"alternateadvancementgroup": "alternateadvancement_group",
	"alternateadvancementtree": "alternateadvancement_tree",
}
const FEATURED_FAMILIES := ["character", "item", "tournament"]
const DESCRIPTIONS := {
	"character": "COLLECTION_INFO_CHARACTER", "characters": "COLLECTION_INFO_CHARACTER",
	"item": "COLLECTION_INFO_ITEM", "tournament_calendar": "COLLECTION_INFO_TOURNAMENT",
	"faction": "COLLECTION_INFO_FACTION",
}

@export var scroll: ScrollContainer

var _root: Dictionary = {}
var _path: Array[String] = []
var _history: Array[Dictionary] = []
var _expanded_help: Label


func show_collections(names: Array[String], fallback: String) -> void:
	_root.clear()
	for name: String in names:
		_add_collection(name)
	if not fallback.is_empty() and not names.has(fallback):
		_add_collection(fallback)
	var level := _root
	for segment: String in _path:
		if not level.has(segment):
			_path.clear()
			_history.clear()
			break
		level = level[segment].children
	_render()


func reset() -> void:
	_path.clear()
	_history.clear()


func back() -> bool:
	if _path.is_empty():
		return false
	var previous: Dictionary = _history.pop_back()
	_path.resize(previous.depth)
	var position: int = previous.position
	_render()
	level_changed.emit(position)
	return true


func title() -> String:
	return tr("CHOOSE_COLLECTION") if _path.is_empty() else _family_title(_path.back())


func display_name(name: String) -> String:
	if name in DESCRIPTIONS:
		return _family_title(name.get_slice("_", 0).trim_suffix("s"))
	if name in FAMILY_LABELS:
		return _family_title(name)
	if name == "alternateadvancementtree":
		return tr("FIELD_ALTERNATE_ADVANCEMENTS")
	return name


func _add_collection(name: String) -> void:
	var path: String = LEGACY_PATHS.get(name, name)
	var parts := path.replace(".", "_").replace("-", "_").split("_", false)
	if parts.is_empty():
		parts.append(name)
	match parts[0]:
		"characters": parts[0] = "character"
		"items": parts[0] = "item"
		"tournaments": parts[0] = "tournament"
	var level := _root
	var entry: Dictionary
	for segment: String in parts:
		if not level.has(segment):
			level[segment] = {"names": [], "children": {}}
		entry = level[segment]
		level = entry.children
	entry.names.append(name)


func _render() -> void:
	_expanded_help = null
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var level := _root
	if not _path.is_empty():
		for index: int in _path.size():
			var group: Dictionary = level[_path[index]]
			if index == _path.size() - 1:
				for name: String in group.names:
					_add_choice(tr("CHOOSE_NAMED_COLLECTION") % display_name(name), name)
			level = group.children
	var keys := level.keys()
	keys.sort()
	if _path.is_empty():
		for index: int in range(FEATURED_FAMILIES.size() - 1, -1, -1):
			var featured: String = FEATURED_FAMILIES[index]
			if level.has(featured):
				keys.erase(featured)
				keys.push_front(featured)
	for key: String in keys:
		var entry: Dictionary = level[key]
		if not entry.children.is_empty() or entry.names.size() > 1:
			var path: Array[String] = [key]
			while entry.names.is_empty() and entry.children.size() == 1:
				var child: String = entry.children.keys()[0]
				path.append(child)
				entry = entry.children[child]
			if entry.children.is_empty() and entry.names.size() == 1:
				var name: String = entry.names[0]
				_add_choice(display_name(name), name)
			else:
				var arrow := "‹" if is_layout_rtl() else "›"
				var label := "%s  %s" % [_family_title(path[-1]), arrow]
				var button := _add_button(label)
				button.pressed.connect(_open.bind(path))
		elif not entry.names.is_empty():
			var name: String = entry.names[0]
			_add_choice(display_name(name), name)
	if _path.is_empty():
		_add_choice(tr("CUSTOM_COLLECTION_OPTION"), "")


func _family_title(key: String) -> String:
	return tr(FAMILY_LABELS[key]) if FAMILY_LABELS.has(key) else key.capitalize()


func _add_button(label: String) -> Button:
	var button := Button.new()
	button.text = label
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 48
	button.clip_text = true
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.tooltip_text = label
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(button)
	return button


func _add_choice(label: String, name: String) -> void:
	var button := _add_button(label)
	button.pressed.connect(func() -> void: collection_chosen.emit(name))
	if name.is_empty():
		return

	var row := HBoxContainer.new()
	add_child(row)
	button.reparent(row)
	var info := Button.new()
	info.icon = INFO_ICON
	info.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.accessibility_name = "%s. %s" % [tr("COLLECTION_INFO"), label]
	info.tooltip_text = info.accessibility_name
	info.custom_minimum_size = Vector2(48, 48)
	info.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_child(info)

	var explanation := Label.new()
	explanation.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explanation.theme_type_variation = &"SecondaryText"
	var description: String = DESCRIPTIONS.get(name, "")
	explanation.text = tr("COLLECTION_EXACT_NAME") % name
	if not description.is_empty():
		explanation.text = tr(description) + "\n" + explanation.text
	explanation.hide()
	add_child(explanation)
	info.pressed.connect(_toggle_help.bind(explanation))


func _toggle_help(explanation: Label) -> void:
	var show_help := not explanation.visible
	if is_instance_valid(_expanded_help):
		_expanded_help.hide()
	_expanded_help = explanation if show_help else null
	explanation.visible = show_help
	if show_help:
		await get_tree().process_frame
		if is_instance_valid(explanation) and explanation.is_visible_in_tree():
			scroll.ensure_control_visible(explanation)


func _open(path: Array[String]) -> void:
	_history.append({"depth": _path.size(), "position": scroll.scroll_vertical})
	_path.append_array(path)
	_render()
	level_changed.emit(0)
