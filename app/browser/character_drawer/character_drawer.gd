extends Control
## Shows character section links or a scrollable Census stats view over the result.

signal section_chosen(key: String)
signal closed(source: Control, stats: bool)

const ResponseTree := preload("../response_tree/response_tree.gd")

var drawer_scroll: ScrollContainer
var _panel: PanelContainer
var _heading: Label
var _close: Button
var _sections: VBoxContainer
var _vitals: VBoxContainer
var _stats: ResponseTree
var _source: Control
var _on_right := false
var _slide: Tween


func _ready() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.026, 0.045, 0.73)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_shade_input)
	_panel = PanelContainer.new()
	add_child(_panel)
	var content := VBoxContainer.new()
	_panel.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	_heading = Label.new()
	_heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_heading.theme_type_variation = &"SectionTitle"
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_heading)
	_close = Button.new()
	_close.text = "×"
	_close.custom_minimum_size = Vector2(48, 48)
	_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close.pressed.connect(close)
	header.add_child(_close)
	drawer_scroll = ScrollContainer.new()
	drawer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	drawer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(drawer_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_scroll.add_child(body)
	_sections = VBoxContainer.new()
	body.add_child(_sections)
	_vitals = VBoxContainer.new()
	body.add_child(_vitals)
	_stats = ResponseTree.new()
	_stats.scroll = drawer_scroll
	_stats.changed.connect(_stats_changed)
	body.add_child(_stats)
	resized.connect(_layout_panel)
	get_viewport().gui_focus_changed.connect(_keep_focus_inside)


func show_sections(sections: Array[Dictionary], character: String, source: Control) -> void:
	for old: Node in _sections.get_children():
		_sections.remove_child(old)
		old.queue_free()
	_heading.text = character
	_stats.hide()
	_vitals.hide()
	_sections.show()
	for section: Dictionary in sections:
		var button := Button.new()
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = section.title
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 48
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_choose.bind(section.key))
		_sections.add_child(button)
	_open(false, source)


func show_stats(record: Dictionary, source: Control) -> void:
	_sections.hide()
	_stats.show()
	_show_vitals(record)
	_stats.show_document(record, false)
	if record.is_empty():
		var empty := Label.new()
		empty.text = tr("NOTHING_LISTED")
		_stats.add_child(empty)
	_open(true, source)


func back() -> void:
	if _on_right and not _stats.at_root():
		_stats.back()
	else:
		close()


func close() -> void:
	hide()
	var source := _source if is_instance_valid(_source) else null
	closed.emit(source, _on_right)
	if source != null and source.is_visible_in_tree():
		source.grab_focus()


func _open(right: bool, source: Control) -> void:
	_on_right = right
	_source = source
	_close.accessibility_name = tr("BACK")
	_close.tooltip_text = tr("BACK")
	_layout_panel()
	show()
	if not (OS.has_feature("web") and JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches") == true):
		var destination := _panel.position.x
		_panel.position.x = size.x if right else -_panel.size.x
		_slide = create_tween()
		_slide.tween_property(_panel, "position:x", destination, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drawer_scroll.set_deferred("scroll_vertical", 0)
	_close.grab_focus()


func _layout_panel() -> void:
	if _slide != null and _slide.is_running():
		_slide.kill()
	var width := minf(size.x * 0.91, 430.0 if _on_right else 340.0)
	_panel.size = Vector2(width, size.y)
	_panel.position = Vector2(size.x - width if _on_right else 0.0, 0.0)


func _keep_focus_inside(focused: Control) -> void:
	if visible and not _panel.is_ancestor_of(focused):
		_close.grab_focus.call_deferred()


func _choose(key: String) -> void:
	close()
	section_chosen.emit(key)


func _shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		close()


func _show_vitals(record: Dictionary) -> void:
	for old: Node in _vitals.get_children():
		_vitals.remove_child(old)
		old.queue_free()
	for key: String in ["health", "power"]:
		var group: Variant = record.get(key)
		var maximum: Variant = group.get("max") if group is Dictionary else null
		if not (maximum is int or maximum is float or maximum is String):
			continue
		var label := Label.new()
		var title := tr("CHARACTER_MAX_HEALTH" if key == "health" else "CHARACTER_MAX_POWER")
		var value := str(int(maximum)) if maximum is float and maximum == floorf(maximum) else str(maximum)
		label.text = "%s · %s" % [title, value]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.theme_type_variation = &"AccentText"
		_vitals.add_child(label)


func _stats_changed(position: int, focus_index: int) -> void:
	_heading.text = tr("FIELD_STATS") if _stats.at_root() else _stats.current_title()
	_vitals.visible = _stats.at_root() and _vitals.get_child_count() > 0
	await get_tree().process_frame
	if not visible or not _on_right:
		return
	if focus_index >= 0:
		_stats.focus_row(focus_index)
	else:
		_close.grab_focus()
	drawer_scroll.scroll_vertical = position
