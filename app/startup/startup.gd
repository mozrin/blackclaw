extends Control
## Shows the branded loading sequence while the browser scene loads.

const BROWSER := "res://browser/census_browser.tscn"
const LANDSCAPE_DIRECTORY := "res://startup/landscapes/"
const LANDSCAPE_MANIFEST := "res://startup/landscapes.json"
const SCENE_HOLD_SECONDS := 3.0
const TRANSITION_SECONDS := 0.42
const MINIMUM_SCENES := 2

@onready var _frame: Control = %Frame
@onready var _current: TextureRect = %Artwork
@onready var _incoming: TextureRect = %Incoming
@onready var _credit: Label = %ArtworkCredit
@onready var _progress: ProgressBar = %Progress
@onready var _failure: VBoxContainer = %Failure

var _landscapes: Dictionary = {}
var _remaining: Array[String] = []
var _current_landscape := ""
var _incoming_landscape := ""
var _portrait := false


func _ready() -> void:
	var preferences := ConfigFile.new()
	if preferences.load("user://preferences.cfg") == OK:
		var locale: String = preferences.get_value("appearance", "locale", TranslationServer.get_locale())
		TranslationServer.set_locale("qya" if locale == "sjn" else locale)
	_progress.accessibility_name = tr("STARTUP_LOADING")
	_frame.resized.connect(_update_artwork_orientation)
	%Retry.pressed.connect(_start)
	_start.call_deferred()


func _start() -> void:
	_failure.hide()
	_progress.show()
	_credit.hide()
	_incoming_landscape = ""
	_incoming.texture = null
	_incoming.modulate.a = 0.0
	modulate.a = 1.0
	var error := ResourceLoader.load_threaded_request(BROWSER)
	if error != OK:
		_show_failure()
		return
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		await _enter_when_loaded()
		return
	if _landscapes.is_empty():
		var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(LANDSCAPE_MANIFEST))
		if manifest is Dictionary:
			_landscapes = manifest
	if _landscapes.is_empty():
		await _enter_when_loaded()
		return
	_remaining.clear()
	_update_artwork_orientation()
	_current_landscape = _next_landscape()
	_current.texture = _load_artwork(_current_landscape)
	_credit.text = _landscapes[_current_landscape].credit
	_credit.show()
	await _play_slideshow()


func _next_landscape() -> String:
	if _remaining.is_empty():
		_remaining.assign(_landscapes.keys())
		_remaining.shuffle()
		if _remaining.size() > 1 and _remaining.back() == _current_landscape:
			_remaining.push_front(_remaining.pop_back())
	return _remaining.pop_back()


func _load_artwork(filename: String) -> Texture2D:
	var orientation := "portrait/" if _portrait else "wide/"
	return load(LANDSCAPE_DIRECTORY + orientation + filename) as Texture2D


func _update_artwork_orientation() -> void:
	var is_portrait := _frame.size.y >= _frame.size.x
	if is_portrait == _portrait:
		return
	_portrait = is_portrait
	if not _current_landscape.is_empty():
		_current.texture = _load_artwork(_current_landscape)
	if not _incoming_landscape.is_empty():
		_incoming.texture = _load_artwork(_incoming_landscape)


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
		_incoming_landscape = _next_landscape()
		_incoming.texture = _load_artwork(_incoming_landscape)
		_credit.text = _landscapes[_incoming_landscape].credit
		var transition := create_tween()
		transition.tween_property(_incoming, "modulate:a", 1.0, TRANSITION_SECONDS)
		await transition.finished
		_current_landscape = _incoming_landscape
		_incoming_landscape = ""
		_current.texture = _incoming.texture
		_incoming.modulate.a = 0.0
		scenes_shown += 1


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
