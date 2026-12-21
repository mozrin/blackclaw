extends Control
## Coordinates the view and the repository's GDScript Census client.

const CensusClient := preload("res://addons/blackclaw_census/census_client.gd")
const QueryInput := preload("query_input/query_input.gd")
const BrowserTheme := preload("browser_theme/browser_theme.gd")
const PAGE_SIZE := 12
const LOCALES := ["en", "th", "ar"]
const PREFERENCES_PATH := "user://preferences.cfg"

@onready var _body: BoxContainer = %Body
@onready var _scroll: ScrollContainer = %Viewport
@onready var _settings: PanelContainer = %QueryPanel
@onready var _languages: OptionButton = %Languages
@onready var _namespace: LineEdit = %Namespace
@onready var _presets: OptionButton = %Presets
@onready var _service: LineEdit = %Service
@onready var _discover: Button = %Discover
@onready var _collections: OptionButton = %Collections
@onready var _collection: LineEdit = %Collection
@onready var _filters: TextEdit = %Filters
@onready var _query: Button = %Query
@onready var _previous: Button = %Previous
@onready var _next: Button = %Next
@onready var _copy: Button = %Copy
@onready var _status: Label = %Status
@onready var _result_title: Label = %ResultTitle
@onready var _tree = %Results

var _census: CensusClient
var _request_pending := false
var _submitted: Dictionary = {}
var _response: Dictionary = {}
var _offset := 0
var _can_advance := false
var _status_key := "STATUS_IDLE"
var _status_values: Array = []
var _touch_start := Vector2.ZERO
var _touch_index := -1
var _touch_field: Control


func _ready() -> void:
	get_viewport().disable_3d = true
	theme = BrowserTheme.create()
	_census = CensusClient.new()
	add_child(_census)
	_setup_languages()
	_setup_namespaces()
	_namespace.text = CensusClient.PS2_PC
	_collection.text = "faction"
	_tree.set_column_titles_visible(true)
	_update_language_text()
	_update_layout()
	_update_actions()
	resized.connect(_update_layout)
	_discover.pressed.connect(_discover_collections)
	_namespace.text_submitted.connect(func(_text: String) -> void: _discover_collections())
	_collection.text_submitted.connect(func(_text: String) -> void: _start_query())
	_query.pressed.connect(_start_query)
	_previous.pressed.connect(func() -> void: _query_page(maxi(_offset - PAGE_SIZE, 0)))
	_next.pressed.connect(func() -> void: _query_page(_offset + PAGE_SIZE))
	_copy.pressed.connect(_copy_response)
	_start_debug_smoke()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_index = event.index
			_touch_start = event.position
			_touch_field = get_viewport().gui_get_focus_owner()
			if is_instance_valid(_touch_field) and _touch_field.get_global_rect().has_point(event.position):
				_touch_field = null
		elif event.index == _touch_index:
			_touch_field = null
	elif event is InputEventScreenDrag and event.index == _touch_index and is_instance_valid(_touch_field):
		var movement: Vector2 = event.position - _touch_start
		if absf(movement.y) >= 20.0 and absf(movement.y) > absf(movement.x):
			if _touch_field is LineEdit or _touch_field is TextEdit:
				_touch_field.release_focus()
			_touch_field = null


func _setup_languages() -> void:
	for label: String in ["English", "ไทย", "العربية"]:
		_languages.add_item(label)
	var preferences := ConfigFile.new()
	preferences.load(PREFERENCES_PATH)
	var locale: String = preferences.get_value("appearance", "locale", OS.get_locale_language())
	var index := maxi(LOCALES.find(locale), 0)
	_languages.select(index)
	TranslationServer.set_locale(LOCALES[index])
	_languages.item_selected.connect(_select_language)


func _setup_namespaces() -> void:
	var namespaces: Array[String] = [
		CensusClient.EQ2, CensusClient.PS2_PC, CensusClient.PS2_PLAYSTATION_US,
		CensusClient.PS2_PLAYSTATION_EU, CensusClient.DCUO, CensusClient.MTGO,
	]
	_presets.add_item("KNOWN_NAMESPACES")
	for namespace_name: String in namespaces:
		_presets.add_item(namespace_name)
	_presets.item_selected.connect(func(index: int) -> void:
		if index > 0:
			_namespace.text = _presets.get_item_text(index)
			_clear_collections()
			_discover_collections()
	)
	_namespace.text_changed.connect(func(_value: String) -> void:
		_presets.select(0)
		_clear_collections()
	)
	_collections.item_selected.connect(func(index: int) -> void:
		if index > 0:
			_collection.text = _collections.get_item_text(index)
	)
	_clear_collections()


func _select_language(index: int) -> void:
	TranslationServer.set_locale(LOCALES[index])
	var preferences := ConfigFile.new()
	preferences.set_value("appearance", "locale", LOCALES[index])
	preferences.save(PREFERENCES_PATH)
	_update_language_text()
	_update_result_title()


func _update_language_text() -> void:
	_languages.tooltip_text = tr("LANGUAGE")
	_presets.set_item_text(0, tr("KNOWN_NAMESPACES"))
	_collections.set_item_text(0, tr("DISCOVERED_COLLECTIONS"))
	_tree.set_column_title(0, tr("FIELD"))
	_tree.set_column_title(1, tr("VALUE"))
	_update_status_text()


func _update_layout() -> void:
	var narrow := size.x < 800.0
	_body.vertical = narrow
	_settings.custom_minimum_size.x = 0.0 if narrow else 310.0


func _clear_collections() -> void:
	_collections.clear()
	_collections.add_item(tr("DISCOVERED_COLLECTIONS"))
	_collections.disabled = true


func _discover_collections() -> void:
	var namespace_name := _namespace.text.strip_edges()
	if namespace_name.is_empty() or _request_pending:
		_set_status("STATUS_NEED_NAMESPACE")
		return
	_set_pending(true, "STATUS_DISCOVERING")
	_census.service_id = _service_id()
	var result: Dictionary = await _census.discover(namespace_name)
	_set_pending(false)
	if not result.ok:
		_show_failure(result)
		return
	var items: Variant = result.data.get("datatype_list")
	if not items is Array:
		_set_status("STATUS_INVALID")
		return
	var names: Array[String] = []
	for value: Variant in items:
		if value is Dictionary and value.get("name") is String:
			names.append(value.name)
	names.sort()
	_clear_collections()
	for item: String in names:
		_collections.add_item(item)
	_collections.disabled = names.is_empty()
	_set_status("STATUS_COLLECTIONS", [names.size()])


func _start_query() -> void:
	if _request_pending:
		return
	var namespace_name := _namespace.text.strip_edges()
	var collection_name := _collection.text.strip_edges()
	if namespace_name.is_empty() or collection_name.is_empty():
		_set_status("STATUS_NEED_QUERY")
		return
	var parsed := QueryInput.parse(_filters.text)
	if not parsed.ok:
		_set_status("STATUS_FILTER_ERROR", [parsed.line])
		return
	_submitted = {
		"namespace": namespace_name, "collection": collection_name,
		"pairs": parsed.pairs, "service_id": _service_id(),
	}
	_offset = 0
	_can_advance = false
	_response = {}
	_tree.clear()
	_update_result_title()
	_query_page(0)


func _query_page(start: int) -> void:
	if _request_pending or _submitted.is_empty():
		return
	var pairs: Array = _submitted.pairs.duplicate()
	pairs.append_array([["c:start", str(start)], ["c:limit", str(PAGE_SIZE)]])
	_set_pending(true, "STATUS_QUERYING")
	_census.service_id = _submitted.service_id
	var result: Dictionary = await _census.query(_submitted.namespace, _submitted.collection, pairs)
	if not result.ok:
		_set_pending(false)
		_show_failure(result)
		return
	_response = result.data
	_offset = start
	var returned: Variant = _response.get("returned")
	if not (returned is float or returned is int):
		var rows: Variant = _response.get(_submitted.collection + "_list")
		returned = rows.size() if rows is Array else 0
	_can_advance = returned >= PAGE_SIZE
	_tree.show_document(_response)
	_update_result_title()
	_set_pending(false)
	_set_status("STATUS_RETURNED", [int(returned), _offset])
	if _body.vertical:
		_reveal_results.call_deferred()


func _update_result_title() -> void:
	_result_title.text = tr("RESULTS") if _submitted.is_empty() else (
		tr("RESULTS_FOR") % [_submitted.namespace, _submitted.collection]
	)


func _reveal_results() -> void:
	var position := _result_title.global_position.y - _scroll.global_position.y
	_scroll.scroll_vertical += roundi(position - 12.0)


func _service_id() -> String:
	var value := _service.text.strip_edges().trim_prefix("s:")
	return "example" if value.is_empty() else value


func _copy_response() -> void:
	if not _response.is_empty():
		DisplayServer.clipboard_set(JSON.stringify(_response, "\t", false))
		_set_status("STATUS_COPY_REQUESTED")


func _set_pending(pending: bool, status: String = "") -> void:
	_request_pending = pending
	_namespace.editable = not pending
	_collection.editable = not pending
	_service.editable = not pending
	_filters.editable = not pending
	_presets.disabled = pending
	_collections.disabled = pending or _collections.item_count <= 1
	_update_actions()
	if not status.is_empty():
		_set_status(status)


func _update_actions() -> void:
	_discover.disabled = _request_pending
	_query.disabled = _request_pending
	_previous.disabled = _request_pending or _offset == 0
	_next.disabled = _request_pending or not _can_advance
	_copy.disabled = _response.is_empty() or _request_pending


func _show_failure(result: Dictionary) -> void:
	match result.get("kind", ""):
		"http":
			_set_status("STATUS_HTTP", [result.get("code", 0)])
		"census":
			_set_status("STATUS_CENSUS")
		"invalid_document":
			_set_status("STATUS_INVALID")
		_:
			_set_status("STATUS_NETWORK")


func _set_status(key: String, values: Array = []) -> void:
	_status_key = key
	_status_values = values
	_update_status_text()


func _update_status_text() -> void:
	_status.text = tr(_status_key) if _status_values.is_empty() else tr(_status_key) % _status_values


func _start_debug_smoke() -> void:
	if not OS.is_debug_build():
		return
	var endpoint := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--blackclaw-smoke-url="):
			endpoint = argument.trim_prefix("--blackclaw-smoke-url=")
	if OS.has_feature("web"):
		var web_endpoint: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(location.search).has('blackclaw-smoke') ? location.origin : ''"
		)
		if web_endpoint is String and not web_endpoint.is_empty():
			endpoint = web_endpoint
	if not endpoint.is_empty():
		_census.base_url = endpoint
		var smoke: Script = load("res://tests/browser_smoke.gd")
		smoke.run.call_deferred(self)
