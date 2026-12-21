extends MarginContainer
## Keeps the query controls inside the visible phone area.

@export var scroll: ScrollContainer

const POINTER_SLOP := 7.0
const MAX_TAP_MSEC := 500

var _elapsed := 0.0
var _insets := Vector4.ZERO
var _press: InputEventMouseButton
var _pressed_at := 0
var _initial_scroll := 0
var _dragging := false
var _replaying_click := false


func _ready() -> void:
	get_viewport().size_changed.connect(_update_insets)
	_update_insets()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.15:
		_elapsed = 0.0
		_update_insets()


func _input(event: InputEvent) -> void:
	if _replaying_click:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		# Godot dispatches the corresponding emulated pointer event first.
		if get_global_rect().has_point(event.position) or _press != null:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_pointer(event)
		elif _press != null:
			_release_pointer(event)
	elif event is InputEventMouseMotion and _press != null:
		_move_pointer(event)


func _begin_pointer(event: InputEventMouseButton) -> void:
	if not scroll.is_visible_in_tree() or not get_global_rect().has_point(event.position):
		return
	_press = event.duplicate()
	_pressed_at = Time.get_ticks_msec()
	_initial_scroll = scroll.scroll_vertical
	_dragging = false
	get_viewport().set_input_as_handled()


func _move_pointer(event: InputEventMouseMotion) -> void:
	var movement := event.position - _press.position
	if not _dragging and movement.length() >= POINTER_SLOP:
		_dragging = true
		var focused := get_viewport().gui_get_focus_owner()
		if focused is LineEdit or focused is TextEdit:
			focused.release_focus()
	if _dragging:
		scroll.scroll_vertical = _initial_scroll - roundi(movement.y)
	get_viewport().set_input_as_handled()


func _release_pointer(event: InputEventMouseButton) -> void:
	var press := _press
	_press = null
	var duration := Time.get_ticks_msec() - _pressed_at
	if not _dragging and not event.canceled and duration < MAX_TAP_MSEC \
			and press.position.distance_to(event.position) < POINTER_SLOP:
		var release := event.duplicate() as InputEventMouseButton
		_replaying_click = true
		get_viewport().push_input(press, true)
		get_viewport().push_input(release, true)
		_replaying_click = false
	get_viewport().set_input_as_handled()


func _update_insets() -> void:
	var scale_factor := get_viewport().get_stretch_transform().get_scale()
	if scale_factor.x <= 0 or scale_factor.y <= 0:
		return
	var focused := get_viewport().gui_get_focus_owner()
	var editing := focused is LineEdit or focused is TextEdit
	var visible_insets := Vector4.ZERO
	if OS.get_name() in ["Android", "iOS"]:
		var safe := DisplayServer.get_display_safe_area()
		var window := get_window().size
		visible_insets = Vector4(
			safe.position.x / scale_factor.x, safe.position.y / scale_factor.y,
			maxi(0, window.x - safe.end.x) / scale_factor.x,
			maxi(DisplayServer.virtual_keyboard_get_height(), window.y - safe.end.y) / scale_factor.y
		)
	elif OS.has_feature("web") and editing:
		var covered: Variant = JavaScriptBridge.eval(
			"window.visualViewport && innerHeight ? Math.max(0, innerHeight - visualViewport.height - visualViewport.offsetTop) / innerHeight : 0"
		)
		if covered is float or covered is int:
			visible_insets.w = float(covered) * get_viewport_rect().size.y
	if visible_insets.is_equal_approx(_insets):
		return
	_insets = visible_insets
	var sides := ["left", "top", "right", "bottom"]
	for index: int in sides.size():
		add_theme_constant_override("margin_" + sides[index], maxi(0, roundi(_insets[index])))
	if editing:
		_keep_field_visible(focused)


func _keep_field_visible(field: Control) -> void:
	# Wait for the safe-area margins to resize the scroll viewport.
	await get_tree().process_frame
	if is_instance_valid(field) and field.has_focus() and scroll.is_ancestor_of(field):
		scroll.ensure_control_visible(field)
