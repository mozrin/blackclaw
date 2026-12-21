extends Control
## Shows the branded loading sequence while the browser scene loads.

const BROWSER := "res://browser/census_browser.tscn"
const ART := [
	preload("everquest-ii.webp"),
	preload("planetside-2.webp"),
	preload("dc-universe.webp"),
	preload("magic-online.webp"),
]
const HORIZONTAL_FOCUS := [0.50, 0.50, 0.88, 0.83]
const SCENE_HOLD_SECONDS := 3.0
const TRANSITION_SECONDS := 0.42
const MINIMUM_SCENES := 2

@onready var _frame: Control = %Frame
@onready var _current: TextureRect = %Artwork
@onready var _incoming: TextureRect = %Incoming
@onready var _progress: ProgressBar = %Progress
@onready var _failure: VBoxContainer = %Failure

var _current_scene := 0
var _incoming_scene := 0


func _ready() -> void:
	var preferences := ConfigFile.new()
	if preferences.load("user://preferences.cfg") == OK:
		var locale: String = preferences.get_value("appearance", "locale", TranslationServer.get_locale())
		TranslationServer.set_locale(locale)
	_progress.accessibility_name = tr("STARTUP_LOADING")
	_frame.resized.connect(_fit_scenes)
	%Retry.pressed.connect(_start)
	_start.call_deferred()


func _start() -> void:
	_failure.hide()
	_progress.show()
	_current_scene = 0
	_current.texture = ART[0]
	_fit_scenes()
	_incoming.modulate.a = 0.0
	modulate.a = 1.0
	var error := ResourceLoader.load_threaded_request(BROWSER)
	if error != OK:
		_show_failure()
		return
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		await _enter_when_loaded()
	else:
		await _play_slideshow()


func _play_slideshow() -> void:
	# Count full seconds from the first rendered frame, after any crossfade.
	await RenderingServer.frame_post_draw
	var scenes_shown := 1
	while true:
		await get_tree().create_timer(SCENE_HOLD_SECONDS).timeout
		match ResourceLoader.load_threaded_get_status(BROWSER):
			ResourceLoader.THREAD_LOAD_LOADED:
				if scenes_shown >= MINIMUM_SCENES:
					var exit := create_tween()
					exit.tween_property(self, "modulate:a", 0.0, TRANSITION_SECONDS)
					await exit.finished
					_enter_browser()
					return
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_show_failure()
				return
		_incoming_scene = scenes_shown % ART.size()
		_incoming.texture = ART[_incoming_scene]
		_fit_scenes()
		var transition := create_tween()
		transition.tween_property(_incoming, "modulate:a", 1.0, TRANSITION_SECONDS)
		await transition.finished
		_current_scene = _incoming_scene
		_current.texture = _incoming.texture
		_fit_scenes()
		_incoming.modulate.a = 0.0
		scenes_shown += 1


func _fit_scenes() -> void:
	_fit_artwork(_current, HORIZONTAL_FOCUS[_current_scene])
	_fit_artwork(_incoming, HORIZONTAL_FOCUS[_incoming_scene])


func _fit_artwork(artwork: TextureRect, horizontal_focus: float) -> void:
	if artwork.texture == null:
		return
	var image_size := artwork.texture.get_size()
	var scale_factor := maxf(_frame.size.x / image_size.x, _frame.size.y / image_size.y)
	artwork.size = image_size * scale_factor
	artwork.position = (_frame.size - artwork.size) * Vector2(horizontal_focus, 0.5)


func _enter_when_loaded() -> void:
	while true:
		match ResourceLoader.load_threaded_get_status(BROWSER):
			ResourceLoader.THREAD_LOAD_LOADED:
				_enter_browser()
				return
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_show_failure()
				return
		await get_tree().process_frame


func _process(_delta: float) -> void:
	if _failure.visible:
		return
	var progress: Array = []
	ResourceLoader.load_threaded_get_status(BROWSER, progress)
	if not progress.is_empty():
		_progress.value = progress[0]


func _enter_browser() -> void:
	var scene := ResourceLoader.load_threaded_get(BROWSER) as PackedScene
	if scene == null or get_tree().change_scene_to_packed(scene) != OK:
		_show_failure()


func _show_failure() -> void:
	modulate.a = 1.0
	_progress.hide()
	_failure.show()
	if OS.has_feature("web"):
		var window := JavaScriptBridge.get_interface("window")
		if window.blackclawStartupFailed != null:
			window.blackclawStartupFailed()
