extends Control
## Coordinates the mobile browser and its public GDScript SDK dependencies.

const CensusClient := preload("res://addons/blackclaw_census/census_client.gd")
const EventStream := preload("res://addons/blackclaw_census/event_stream.gd")
const QueryInput := preload("query_input/query_input.gd")
const BrowserTheme := preload("browser_theme/browser_theme.gd")
const GameGallery := preload("game_gallery/game_gallery.gd")
const Equipment := preload("character_equipment/character_equipment.gd")
const ServiceAccess := preload("service_access/service_access.gd")
const BACK_ICON := preload("browser_theme/back.png")
const PAGE_SIZE := 12
const LANGUAGES := {
	"en": "English", "th": "ไทย", "vi": "Tiếng Việt", "id": "Bahasa Indonesia",
	"ms": "Bahasa Melayu", "fil": "Filipino", "my": "မြန်မာ", "km": "ខ្មែរ",
	"lo": "ລາວ", "zh_CN": "简体中文", "ja": "日本語", "ko": "한국어",
	"hi": "हिन्दी", "bn": "বাংলা", "ar": "العربية", "es": "Español",
	"pt_BR": "Portuguese", "fr": "Français", "de": "Deutsch", "ru": "Русский",
	"tlh": "Klingon", "qgv": "Vulcan", "qya": "Elvish",
}
const PREFERENCES_PATH := "user://preferences.cfg"
const GAME_NAMESPACES := [CensusClient.EQ2, CensusClient.PS2_PC, CensusClient.DCUO, CensusClient.MTGO]
const PLANETSIDE_NAMESPACES := [CensusClient.PS2_PC, CensusClient.PS2_PLAYSTATION_US, CensusClient.PS2_PLAYSTATION_EU]
const GAME_ABBREVIATIONS := ["EQ2", "PS2", "DCUO", "MTGO"]
const GAME_COLLECTIONS := ["character", "item", "character", "tournament_calendar"]
const EXAMPLE_IDS := ["502511604703", "80", "562949958882512", "184612"]
const OPERATION_LABELS := [
	"OP_QUERY", "OP_LOOKUP", "OP_COUNT", "OP_XML_QUERY", "OP_XML_LOOKUP",
	"OP_XML_COUNT", "OP_XML_DISCOVER", "OP_IMAGE", "OP_EVENTS",
]

enum { QUERY, LOOKUP, COUNT, XML_QUERY, XML_LOOKUP, XML_COUNT, XML_DISCOVER, IMAGE, EVENTS }
enum Page { HOME, RESULTS, ADVANCED, DETAILS, REQUEST, COLLECTIONS, SERVICE, CREDITS, GAME, PLATFORM, NAMESPACE, LANGUAGES_PAGE }

@onready var _body: BoxContainer = %Body
@onready var _scroll: ScrollContainer = %Viewport
@onready var _settings: PanelContainer = %QueryPanel
@onready var _languages: Button = %Languages
@onready var _language_list: VBoxContainer = %LanguageList
@onready var _gallery: GameGallery = %Games
@onready var _namespace: LineEdit = %Namespace
@onready var _service: LineEdit = %Service
@onready var _collections: Button = %Collections
@onready var _collection_picker = %CollectionPicker
@onready var _collection: LineEdit = %Collection
@onready var _operation: OptionButton = %Operation
@onready var _identifier: LineEdit = %Identifier
@onready var _filters: TextEdit = %Filters
@onready var _query: Button = %Query
@onready var _previous: Button = %Previous
@onready var _next: Button = %Next
@onready var _copy: Button = %Copy
@onready var _status: Label = %Status
@onready var _result_title: Label = %ResultTitle
@onready var _tree = %Results
@onready var _xml: RichTextLabel = %RawText
@onready var _image: TextureRect = %ResultImage
@onready var _summary: Label = %Summary
@onready var _request_label: Label = %Request

var _census: CensusClient
var _stream: EventStream
var _request_pending := false
var _submitted: Dictionary = {}
var _response: Dictionary = {}
var _copy_text := ""
var _record_image_path := ""
var _offset := 0
var _can_advance := false
var _selected_game := -2
var _game_origin := Page.HOME
var _game_namespace := ""
var _game_platform := ""
var _game_heading := ""
var _game_flight: TextureRect
var _status_key := "STATUS_IDLE"
var _status_values: Array = []
var _stream_open := false
var _event_count := 0
var _fixture_stream_endpoint := ""
var _page := Page.HOME
var _credits_origin := Page.HOME
var _credits_scroll := 0
var _language_origin := Page.HOME
var _language_scroll := 0
var _service_origin := Page.HOME
var _service_scroll := 0
var _active_service := ""
var _service_chosen := false
var _remember_service := false
var _service_feedback_key := ""
var _advanced_origin := Page.HOME
var _has_results := false
var _search_scroll := 0
var _return_scroll := 0
var _search_focus: Control
var _record_title := ""
var _search_feedback := false
var _collection_cache: Dictionary = {}
var _collection_requests: Dictionary = {}
var _collection_origin := Page.HOME
var _editing_collection := false
var _page_transition := 0


func _ready() -> void:
	get_viewport().disable_3d = true
	_census = CensusClient.new("")
	add_child(_census)
	_stream = EventStream.new()
	add_child(_stream)
	_stream.state_changed.connect(_on_stream_state)
	_stream.frame_received.connect(_show_event)
	_stream.failed.connect(_on_stream_failure)
	_setup_languages()
	_setup_controls()
	_restore_service()
	_show_game(-1)
	_update_language_text()
	_update_layout()
	resized.connect(_update_layout)
	%Version.text = "Blackclaw v%s" % ProjectSettings.get_setting("application/config/version")
	if OS.has_feature("web"):
		_announce_startup_ready.call_deferred()
	_start_debug_smoke()


func _announce_startup_ready() -> void:
	await RenderingServer.frame_post_draw
	var window := JavaScriptBridge.get_interface("window")
	if window.blackclawStartupReady != null:
		window.blackclawStartupReady()


func _setup_languages() -> void:
	var group := ButtonGroup.new()
	for index: int in LANGUAGES.size():
		var button := Button.new()
		button.custom_minimum_size.y = 48
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = LANGUAGES.values()[index]
		button.toggle_mode = true
		button.button_group = group
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_select_language.bind(index))
		_language_list.add_child(button)
	_languages.pressed.connect(_open_languages)
	var preferences := ConfigFile.new()
	preferences.load(PREFERENCES_PATH)
	var locale: String = preferences.get_value("appearance", "locale", OS.get_locale())
	var language := TranslationServer.standardize_locale(locale).get_slice("_", 0)
	if language == "tl":
		language = "fil"
	elif language == "sjn":
		language = "qya"
	var selected := 0
	for supported: String in LANGUAGES:
		if supported.get_slice("_", 0) == language:
			selected = LANGUAGES.keys().find(supported)
			break
	_apply_locale(selected)


func _apply_locale(index: int) -> void:
	var active: Button = _language_list.get_child(index)
	active.set_pressed_no_signal(true)
	TranslationServer.set_locale(LANGUAGES.keys()[index])


func _setup_controls() -> void:
	_gallery.game_selected.connect(_select_game)
	for key: String in OPERATION_LABELS:
		_operation.add_item(tr(key))
	%OtherNamespace.pressed.connect(_open_namespace_entry)
	%OpenNamespace.pressed.connect(_open_custom_namespace)
	_namespace.text_changed.connect(func(value: String) -> void:
		%OpenNamespace.disabled = value.strip_edges().is_empty()
	)
	%PlatformPC.pressed.connect(_open_platform.bind(CensusClient.PS2_PC, "PLATFORM_PC"))
	%PlatformUS.pressed.connect(_open_platform.bind(CensusClient.PS2_PLAYSTATION_US, "PLATFORM_US"))
	%PlatformEU.pressed.connect(_open_platform.bind(CensusClient.PS2_PLAYSTATION_EU, "PLATFORM_EU"))
	_operation.item_selected.connect(_operation_changed)
	_collections.pressed.connect(_open_collection_picker)
	_collection_picker.collection_chosen.connect(_select_collection)
	_collection_picker.level_changed.connect(_collection_level_changed)
	%CollectionRetry.pressed.connect(_discover_collections)
	_namespace.text_submitted.connect(func(_text: String) -> void: _open_custom_namespace())
	_identifier.text_submitted.connect(func(_text: String) -> void: _start_query())
	_collection.text_submitted.connect(func(_text: String) -> void: _start_query())
	_query.pressed.connect(_start_query)
	_previous.pressed.connect(func() -> void: _query_page(maxi(_offset - _submitted.page_size, 0)))
	_next.pressed.connect(func() -> void: _query_page(_offset + _submitted.page_size))
	_copy.pressed.connect(_copy_response)
	%RecordImage.pressed.connect(_preview_record_image)
	%Home.pressed.connect(_go_home)
	%Back.pressed.connect(_navigate_back)
	%Copyright.pressed.connect(_open_credits)
	%OpenService.pressed.connect(_open_service)
	%ServiceSignup.pressed.connect(ServiceAccess.open_signup)
	%UsePersonalService.pressed.connect(_use_personal_service)
	%ContinueWithoutService.pressed.connect(func() -> void: _choose_service("", false))
	_service.text_changed.connect(_lowercase_service_entry)
	_service.text_submitted.connect(func(_text: String) -> void: _use_personal_service())
	%OpenResults.pressed.connect(func() -> void: _open_results())
	%AdvancedToggle.pressed.connect(_open_advanced)
	%AdvancedDone.pressed.connect(_close_advanced)
	%OpenRequest.pressed.connect(_open_request)
	%PauseEvents.pressed.connect(_stream.stop)
	_tree.changed.connect(_record_level_changed)
	_tree.character_drawer_requested.connect(_open_character_drawer)
	%CharacterDrawer.section_chosen.connect(_tree.open_character_section)
	%CharacterDrawer.closed.connect(_close_character_drawer)
	_tree.resolve_reference = _resolve_record_reference
	_tree.resolve_advancement_names = _resolve_advancement_names
	_tree.resolve_equipment_previews = _resolve_equipment_previews
	_tree.resolve_equipment_item = _resolve_equipment_item
	%ExampleID.pressed.connect(func() -> void:
		if _selected_game >= 0:
			_identifier.text = EXAMPLE_IDS[_selected_game]
			_start_query()
	)
	_update_collection_button()


func _select_game(index: int) -> void:
	if _request_pending:
		return
	var from := _gallery.card_rect(index)
	if index == 1:
		_show_game(index)
		_game_heading = GameGallery.GAMES[index]
		_game_platform = ""
		_page = Page.PLATFORM
		_update_page_visibility()
		_scroll_to(0, %PlatformPC)
	else:
		_open_game(index, GAME_NAMESPACES[index], "", Page.HOME)
	_animate_game_bar(from)


func _open_platform(namespace_name: String, platform: String) -> void:
	_open_game(1, namespace_name, platform, Page.PLATFORM)


func _open_namespace_entry() -> void:
	if _request_pending:
		return
	_show_game(-1)
	_namespace.clear()
	%OpenNamespace.disabled = true
	_page = Page.NAMESPACE
	_update_page_visibility()
	_scroll_to(0, %Back)


func _open_custom_namespace() -> void:
	var namespace_name := _namespace.text.strip_edges()
	if not namespace_name.is_empty() and not _request_pending:
		_open_game(-1, namespace_name, "", Page.NAMESPACE)


func _open_game(index: int, namespace_name: String, platform: String, origin: Page) -> void:
	_game_namespace = namespace_name
	_game_platform = platform
	_game_heading = GameGallery.GAMES[index] if index >= 0 else namespace_name
	_game_origin = origin
	_collection.text = GAME_COLLECTIONS[index] if index >= 0 else ""
	_editing_collection = false
	_identifier.clear()
	_filters.clear()
	for field: LineEdit in [%Projection, %Sort, %Join, %Resolve, %AssetPath, %EventCharacters, %EventWorlds, %EventNames]:
		field.clear()
	%PageSize.text = str(PAGE_SIZE)
	_has_results = false
	_submitted.clear()
	_search_feedback = false
	%SearchStatus.hide()
	_tree.reset_navigation()
	var operation := LOOKUP if index >= 0 else QUERY
	_operation.select(operation)
	_update_collection_button()
	_show_game(index)
	_operation_changed(operation)
	_dismiss_keyboard()
	_page = Page.GAME
	_update_page_visibility()
	_scroll_to(0, _operation)
	_discover_collections.call_deferred()


func _show_game(index: int) -> void:
	if _selected_game == index:
		return
	_selected_game = index
	var appearance := index if index >= 0 else 1
	_gallery.select(index)
	%GameBarArt.texture = GameGallery.artwork(appearance)
	%GameBarShade.texture = GameGallery.shade(true)
	%GameBarArt.visible = index >= 0
	%GameBarShade.visible = index >= 0
	%GameBar.color = Color("#0c1220").lerp(GameGallery.ACCENTS[appearance], 0.14)
	theme = BrowserTheme.create(GameGallery.ACCENTS[appearance])
	%Background.color = Color("#090e1b").lerp(GameGallery.ACCENTS[appearance], 0.045)


func _animate_game_bar(from: Rect2) -> void:
	if OS.has_feature("web") and JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches") == true:
		return
	var art := TextureRect.new()
	art.texture = %GameBarArt.texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	_game_flight = art
	art.global_position = from.position
	art.size = from.size
	await get_tree().process_frame
	if not is_instance_valid(art) or art.is_queued_for_deletion():
		return
	var target: Rect2 = %GameBar.get_global_rect()
	var motion := create_tween().bind_node(art).set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(art, "global_position", target.position, 0.24)
	motion.tween_property(art, "size", target.size, 0.24)
	motion.tween_property(art, "modulate:a", 0.0, 0.14).set_delay(0.10)
	motion.chain().tween_callback(art.queue_free)


func _clear_game_flight() -> void:
	if is_instance_valid(_game_flight):
		_game_flight.queue_free()


func _select_collection(choice: String) -> void:
	_editing_collection = choice.is_empty()
	if not _editing_collection:
		_collection.text = choice
	_collection.visible = _editing_collection
	_update_collection_button()
	_close_collection_picker(_collection if _editing_collection else _collections)


func _game_for(namespace_name: String) -> int:
	match namespace_name.get_slice(":", 0):
		"eq2": return 0
		"ps2", "ps2ps4us", "ps2ps4eu": return 1
		"dcuo": return 2
		"mtgo": return 3
		_: return -1


func _operation_changed(index: int) -> void:
	if index != EVENTS and _stream_open:
		_stream.stop()
	%IdentifierFields.visible = index in [LOOKUP, XML_LOOKUP]
	%AssetFields.visible = index == IMAGE
	%EventFields.visible = index == EVENTS
	%CollectionLabel.visible = index not in [IMAGE, EVENTS, XML_DISCOVER]
	_collections.visible = %CollectionLabel.visible
	_collection.visible = _collections.visible and _editing_collection
	%ExampleID.visible = index == LOOKUP and _selected_game >= 0
	_filters.visible = index not in [IMAGE, EVENTS, XML_DISCOVER]
	%FiltersLabel.visible = _filters.visible
	%FiltersHint.visible = _filters.visible
	%PageSize.visible = index in [QUERY, XML_QUERY]
	%PageSizeLabel.visible = %PageSize.visible
	for control: Control in [%Projection, %ProjectionLabel, %Sort, %SortLabel, %Join, %JoinLabel, %Resolve, %ResolveLabel]:
		control.visible = _filters.visible
	_update_actions()


func _select_language(index: int) -> void:
	_apply_locale(index)
	var preferences := ConfigFile.new()
	preferences.set_value("appearance", "locale", LANGUAGES.keys()[index])
	preferences.save(PREFERENCES_PATH)
	_update_language_text()
	_update_result_title()
	if _page == Page.LANGUAGES_PAGE:
		_close_languages()


func _update_language_text() -> void:
	_languages.tooltip_text = tr("LANGUAGE")
	_languages.accessibility_name = tr("LANGUAGE")
	%Copyright.accessibility_name = tr("CREDITS_TITLE")
	%Home.tooltip_text = tr("HOME")
	%Home.accessibility_name = tr("HOME")
	_update_game_bar()
	_update_collection_button()
	for index: int in OPERATION_LABELS.size():
		_operation.set_item_text(index, tr(OPERATION_LABELS[index]))
	_tree.refresh()
	_show_collection_options()
	_update_back_icon()
	%GameBarShade.flip_h = is_layout_rtl()
	_update_actions()
	_update_status_text()
	%ServiceFeedback.text = tr(_service_feedback_key)


func _update_layout() -> void:
	_clear_game_flight()
	var narrow := size.x < 730.0
	_gallery.columns = 4 if size.x >= size.y * 1.85 else 2
	var scale_factor := maxf(get_viewport().get_stretch_transform().get_scale().y, 0.45)
	var other: Button = %OtherNamespace
	other.custom_minimum_size.y = maxf(48.0, 44.0 / scale_factor)
	other.add_theme_font_size_override("font_size", maxi(16, roundi(13.0 / scale_factor)))
	_body.vertical = narrow
	_settings.custom_minimum_size.x = 0 if narrow else clampf(size.x * 0.32, 306, 425)
	%Brand.add_theme_font_size_override("font_size", 18 if size.x < 370 else 22)
	_update_page_visibility()


func _update_page_visibility() -> void:
	var narrow := _body.vertical
	var home := _page == Page.HOME
	var workbench := _page == Page.GAME or (_page == Page.RESULTS and not narrow)
	%HomePage.visible = home
	_scroll.visible = not home
	%PlatformPage.visible = _page == Page.PLATFORM
	%NamespacePage.visible = _page == Page.NAMESPACE
	_update_game_bar()
	_settings.visible = workbench
	%OpenResults.visible = narrow and workbench and _has_results
	%ResultPanel.visible = _page in [Page.RESULTS, Page.DETAILS] or (workbench and not narrow and _has_results)
	%ResultPanel.theme_type_variation = &"FullResult" if narrow or _page == Page.DETAILS else &"PanelContainer"
	_body.visible = _settings.visible or %ResultPanel.visible
	%AdvancedPage.visible = _page == Page.ADVANCED
	%RequestPage.visible = _page == Page.REQUEST
	%CollectionPage.visible = _page == Page.COLLECTIONS
	%ServicePage.visible = _page == Page.SERVICE
	%CreditsPage.visible = _page == Page.CREDITS
	%LanguagePage.visible = _page == Page.LANGUAGES_PAGE
	%Home.disabled = not _service_chosen
	var root_result := _page != Page.DETAILS
	%Back.visible = _page in [Page.CREDITS, Page.LANGUAGES_PAGE] or (_page != Page.HOME and _service_chosen)
	_update_back_icon()
	_result_title.visible = not (_page == Page.DETAILS and _tree.on_equipment_grid())
	_copy.get_parent().visible = root_result
	%StatusPanel.visible = root_result and (_record_title.is_empty() or _status_key not in ["STATUS_RECORD", "STATUS_RETURNED"])
	_summary.visible = root_result and not _summary.text.is_empty()
	%OpenRequest.visible = root_result and not _request_label.text.is_empty()
	%RecordImage.visible = root_result and not _record_image_path.is_empty()
	%PauseEvents.visible = root_result and _stream_open
	var paginated: bool = _submitted.get("operation", -1) in [QUERY, XML_QUERY]
	_previous.visible = root_result and paginated and _offset > 0
	_next.visible = root_result and paginated and _can_advance
	_copy.visible = root_result and not _copy_text.is_empty()
	var margin := maxi(12, roundi((size.x - 1230.0) / 2.0))
	if not workbench:
		margin = maxi(12, roundi((size.x - 780.0) / 2.0))
	%PageMargin.add_theme_constant_override("margin_left", margin)
	%PageMargin.add_theme_constant_override("margin_right", margin)


func _update_game_bar() -> void:
	var game_page := _page in [
		Page.GAME, Page.PLATFORM, Page.RESULTS, Page.DETAILS, Page.ADVANCED, Page.COLLECTIONS, Page.REQUEST,
	]
	var abbreviation := ""
	if game_page and _selected_game >= 0:
		abbreviation = GAME_ABBREVIATIONS[_selected_game]
	%Brand.text = "Blackclaw" if abbreviation.is_empty() else "Blackclaw " + abbreviation
	var equipment: bool = _page == Page.DETAILS and _tree.in_equipment()
	var profile := _page == Page.RESULTS and _is_eq2_profile()
	%GameBar.visible = game_page and not (equipment or profile)
	%GameBarTitle.text = _game_heading if _game_platform.is_empty() else "%s · %s" % [_game_heading, tr(_game_platform)]
	%CharacterBar.visible = equipment or profile
	if not %CharacterBar.visible:
		return
	var record: Dictionary = _tree.equipment_owner() if equipment else _response
	var name_data: Variant = record.get("name")
	var name_text: Variant = name_data.get("first") if name_data is Dictionary else name_data
	var character_name: String = name_text if name_text is String and not name_text.is_empty() else _record_title
	var server := Equipment.world(record)
	%CharacterContext.text = character_name if server.is_empty() else "%s · %s" % [character_name, server]
	%CharacterSection.visible = equipment
	%CharacterSection.text = tr("FIELD_EQUIPMENT").to_upper()


func _is_eq2_profile() -> bool:
	return _submitted.get("namespace") == CensusClient.EQ2 and _submitted.get("collection") == "character" \
		and _submitted.get("operation") == LOOKUP and not _record_title.is_empty() and _tree.visible


func _update_back_icon() -> void:
	if is_layout_rtl():
		var mirrored := BACK_ICON.get_image()
		mirrored.flip_x()
		%Back.icon = ImageTexture.create_from_image(mirrored)
	else:
		%Back.icon = BACK_ICON
	var label := tr("BACK_TO_SEARCH" if _page == Page.RESULTS else "BACK")
	%Back.accessibility_name = label
	%Back.tooltip_text = label


func _go_home() -> void:
	if not _service_chosen:
		return
	_dismiss_keyboard()
	_service.clear()
	ServiceAccess.configure_web_keyboard(false)
	if _stream_open:
		_stream.stop()
	_clear_game_flight()
	_page = Page.HOME
	_game_namespace = ""
	_show_game(-1)
	_tree.reset_navigation()
	_update_page_visibility()
	_scroll_to(0, %Home)


func _open_languages() -> void:
	if _page == Page.LANGUAGES_PAGE:
		_close_languages()
		return
	_dismiss_keyboard()
	_language_origin = _page
	_language_scroll = _scroll.scroll_vertical
	_page = Page.LANGUAGES_PAGE
	_update_page_visibility()
	_scroll_to(0, %Back)


func _close_languages() -> void:
	_page = _language_origin
	_update_result_title()
	_update_page_visibility()
	_scroll_to(_language_scroll, _languages)


func _open_credits() -> void:
	if _page == Page.CREDITS:
		return
	if _page == Page.LANGUAGES_PAGE and _language_origin == Page.CREDITS:
		_close_languages()
		return
	_dismiss_keyboard()
	_credits_origin = _page
	_credits_scroll = _scroll.scroll_vertical
	_page = Page.CREDITS
	_update_page_visibility()
	_scroll_to(0, %Back)


func _return_to_search() -> void:
	_page = Page.GAME
	_update_page_visibility()
	_scroll_to(_search_scroll, _search_focus)


func _open_results() -> void:
	if _page == Page.GAME:
		_search_scroll = _scroll.scroll_vertical
		var focused := get_viewport().gui_get_focus_owner()
		_search_focus = focused if focused is Button and _settings.is_ancestor_of(focused) else _query
	_dismiss_keyboard()
	_has_results = true
	_search_feedback = false
	%SearchStatus.hide()
	_page = Page.RESULTS
	_update_page_visibility()
	_scroll_to(0, %Back, not _body.vertical)


func _open_advanced() -> void:
	_advanced_origin = _page
	_return_scroll = _scroll.scroll_vertical
	_dismiss_keyboard()
	_page = Page.ADVANCED
	_update_page_visibility()
	_scroll_to(0, %Back)


func _close_advanced() -> void:
	_dismiss_keyboard()
	_page = _advanced_origin
	_update_page_visibility()
	_scroll_to(_return_scroll, %AdvancedToggle)
	_discover_collections()


func _open_request() -> void:
	_return_scroll = _scroll.scroll_vertical
	_page = Page.REQUEST
	_update_page_visibility()
	_scroll_to(0, %Back)


func _close_request() -> void:
	_page = Page.RESULTS
	_update_page_visibility()
	_scroll_to(_return_scroll, %OpenRequest)


func _open_character_drawer(stats: bool, source: Control) -> void:
	if stats:
		var record: Dictionary = _tree.equipment_owner() if _tree.on_equipment_grid() else _response
		var attributes: Variant = record.get("stats")
		%CharacterDrawer.show_stats(attributes if attributes is Dictionary else {}, source)
	else:
		%CharacterDrawer.show_sections(_tree.character_sections(), _record_title, source)
	%SafeArea.scroll = %CharacterDrawer.drawer_scroll


func _close_character_drawer(source: Control, stats: bool) -> void:
	%SafeArea.scroll = _scroll
	if not is_instance_valid(source):
		var replacement := _tree.find_child("CharacterStats" if stats else "CharacterSections", true, false) as Control
		if replacement != null:
			replacement.grab_focus()


func _record_level_changed(position: int, focus_index: int) -> void:
	if _page in [Page.LANGUAGES_PAGE, Page.CREDITS]:
		return
	if not _tree.at_root():
		_page = Page.DETAILS
	elif _page == Page.DETAILS:
		_page = Page.RESULTS
	else:
		return
	_update_result_title()
	_update_page_visibility()
	_scroll_to(position, %Back if _page == Page.DETAILS and focus_index == -1 else null, false, focus_index)


func _resolve_record_reference(reference: Dictionary) -> Dictionary:
	if not reference.database_id.is_valid_int() or not reference.world_id.is_valid_int() or not reference.source_id.is_valid_int():
		return {"message": "STATUS_LINKED_CHARACTER_UNAVAILABLE"}
	var database_id: int = reference.database_id.to_int()
	var world_id: int = reference.world_id.to_int()
	var source_id: int = reference.source_id.to_int()
	# EQ2 public IDs encode the original world and the 32-bit database ID.
	# A transfer can change the current world without changing the public ID.
	if database_id <= 0 or database_id >= 0xffffffff or world_id <= 0 or source_id >> 32 != world_id:
		return {"message": "STATUS_LINKED_CHARACTER_UNAVAILABLE"}
	var character_id := str((world_id << 32) | database_id)
	_census.service_id = _submitted.service_id
	var result: Dictionary = await _census.character(CensusClient.EQ2, character_id)
	if not result.ok:
		return {"message": "STATUS_LINKED_CHARACTER_FAILED"}
	var character := result.data as CensusClient.Character
	if character == null or character.id != character_id:
		return {"message": "STATUS_LINKED_CHARACTER_UNAVAILABLE"}
	return {"document": character.raw}


func _resolve_advancement_names(entries: Array) -> Dictionary:
	var tree_ids := PackedStringArray()
	for entry: Variant in entries:
		if entry is Dictionary:
			var tree_id := _census_identifier(entry.get("treeID"))
			if not tree_id.is_empty() and tree_id not in tree_ids:
				tree_ids.append(tree_id)
	if tree_ids.is_empty():
		return {}
	_census.service_id = _submitted.service_id
	var result := await _census.query(CensusClient.EQ2, "alternateadvancement", [
		["id", ",".join(tree_ids)],
		["c:show", "id,alternateadvancementnode_list.nodeid,alternateadvancementnode_list.name"],
		["c:limit", str(tree_ids.size())],
	])
	var names := {}
	if not result.ok:
		return names
	var trees: Variant = result.data.get("alternateadvancement_list")
	if not trees is Array:
		return names
	for tree: Variant in trees:
		if not tree is Dictionary or not tree.get("alternateadvancementnode_list") is Array:
			continue
		var nodes := {}
		for node: Variant in tree.alternateadvancementnode_list:
			if node is Dictionary and node.get("name") is String:
				nodes[_census_identifier(node.get("nodeid"))] = node.name
		names[_census_identifier(tree.get("id"))] = nodes
	return names


func _resolve_equipment_previews(record: Dictionary) -> Dictionary:
	var identifiers := PackedStringArray()
	for key: String in [Equipment.EQUIPPED, Equipment.APPEARANCE]:
		for slot: Dictionary in Equipment.slots(record, key):
			var identifier := _census_identifier(Equipment.item(slot).get("id"))
			if not identifier.is_empty() and identifier not in identifiers:
				identifiers.append(identifier)
	if identifiers.is_empty():
		return {}
	_census.service_id = _submitted.service_id
	var result := await _census.query(CensusClient.EQ2, "item", [
		["id", ",".join(identifiers)], ["c:show", "id,displayname,typeinfo.wieldstyle"], ["c:limit", str(identifiers.size())],
	])
	var names := {}
	if result.ok and result.data.get("item_list") is Array:
		for item: Variant in result.data.item_list:
			if item is Dictionary and not _census_identifier(item.get("id")).is_empty():
				names[_census_identifier(item.get("id"))] = item
	return names


func _resolve_equipment_item(identifier: String) -> Dictionary:
	_census.service_id = _submitted.service_id
	var result := await _census.lookup(CensusClient.EQ2, "item", identifier)
	if result.ok and result.data.get("item_list") is Array:
		for item: Variant in result.data.item_list:
			if item is Dictionary and _census_identifier(item.get("id")) == identifier:
				return item
	return {}


func _census_identifier(value: Variant) -> String:
	if value is float and value == floorf(value) and absf(value) < 9007199254740992.0:
		return str(int(value))
	var text := str(value)
	return text if text.is_valid_int() else ""


func _scroll_to(position: int, focus: Control = null, reveal_result := false, focus_index := -1) -> void:
	_page_transition += 1
	var transition := _page_transition
	# Container minimum sizes settle after the visibility and content change.
	await get_tree().process_frame
	if transition != _page_transition:
		return
	if is_instance_valid(focus) and focus.is_visible_in_tree():
		focus.grab_focus()
	if focus_index >= 0:
		_tree.focus_row(focus_index)
	if reveal_result:
		position = _scroll.scroll_vertical + roundi(_result_title.global_position.y - _scroll.global_position.y - 12.0)
	_scroll.scroll_vertical = position


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _navigate_back():
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		_navigate_back()


func _navigate_back() -> bool:
	if %CharacterDrawer.visible:
		%CharacterDrawer.back()
		return true
	if _page == Page.LANGUAGES_PAGE:
		_close_languages()
		return true
	if _page == Page.CREDITS:
		_page = _credits_origin
		_update_page_visibility()
		_scroll_to(_credits_scroll, %Copyright)
		return true
	if not _service_chosen:
		return true
	_clear_game_flight()
	match _page:
		Page.GAME:
			if _stream_open:
				_stream.stop()
			match _game_origin:
				Page.PLATFORM:
					_game_platform = ""
					_page = Page.PLATFORM
					_update_page_visibility()
					_scroll_to(0, %PlatformPC)
				Page.NAMESPACE:
					_page = Page.NAMESPACE
					_update_page_visibility()
					_scroll_to(0, %OpenNamespace)
				_: _go_home()
		Page.PLATFORM, Page.NAMESPACE: _go_home()
		Page.SERVICE: _close_service()
		Page.RESULTS: _return_to_search()
		Page.DETAILS: _tree.back()
		Page.ADVANCED: _close_advanced()
		Page.REQUEST: _close_request()
		Page.COLLECTIONS:
			if not _collection_picker.back():
				_close_collection_picker(_collections)
		_: return false
	return true


func _update_collection_button() -> void:
	var name := _collection.text.strip_edges()
	if _editing_collection:
		name = tr("CUSTOM_COLLECTION_OPTION")
	elif name.is_empty():
		name = tr("CHOOSE_COLLECTION")
	else:
		name = _collection_picker.display_name(name)
	_collections.text = name
	_collections.accessibility_name = "%s. %s" % [tr("COLLECTION"), name]


func _open_collection_picker() -> void:
	_collection_origin = _page
	_return_scroll = _scroll.scroll_vertical
	_dismiss_keyboard()
	_collection_picker.reset()
	_page = Page.COLLECTIONS
	_update_page_visibility()
	_show_collection_options()
	_scroll_to(0, %Back)
	_discover_collections()


func _close_collection_picker(focus: Control) -> void:
	_page = _collection_origin
	_update_page_visibility()
	_scroll_to(_return_scroll, focus)


func _collection_level_changed(position: int) -> void:
	%CollectionHeading.text = _collection_picker.title()
	_scroll_to(position, %Back)


func _collection_key() -> Array:
	return [_game_namespace, _service_id()]


func _show_collection_options() -> void:
	if _page != Page.COLLECTIONS:
		return
	var key := _collection_key()
	var options: Array[String] = []
	options.assign(_collection_cache.get(key, []))
	var fallback := "" if _editing_collection else _collection.text.strip_edges()
	_collection_picker.show_collections(options, fallback)
	%CollectionHeading.text = _collection_picker.title()
	%CollectionRetry.hide()
	var loading := _collection_requests.has(key)
	%CollectionFeedback.visible = loading or String(key[0]).is_empty()
	%CollectionFeedback.text = tr("STATUS_DISCOVERING" if loading else "STATUS_NEED_NAMESPACE")


func _discover_collections() -> void:
	if not _service_chosen:
		return
	var key := _collection_key()
	var namespace_name: String = key[0]
	if namespace_name.is_empty() or _collection_cache.has(key) or _collection_requests.has(key):
		return
	_collection_requests[key] = true
	_show_collection_options()
	_census.service_id = key[1]
	var result: Dictionary = await _census.discover(namespace_name)
	_collection_requests.erase(key)
	var items: Variant = result.data.get("datatype_list") if result.ok and result.data is Dictionary else null
	if items is Array:
		var names: Array[String] = []
		for value: Variant in items:
			if value is Dictionary and value.get("name") is String and not names.has(value.name):
				names.append(value.name)
		names.sort()
		_collection_cache[key] = names
	if _page != Page.COLLECTIONS or key != _collection_key():
		return
	_show_collection_options()
	if not _collection_cache.has(key):
		%CollectionFeedback.text = tr("COLLECTION_LOAD_FAILED")
		%CollectionFeedback.show()
		%CollectionRetry.show()


func _start_query() -> void:
	if _request_pending or not _service_chosen:
		return
	_search_feedback = true
	var operation := _operation.selected
	if operation == EVENTS:
		_toggle_events()
		return
	var namespace_name := _game_namespace
	var collection_name := _collection.text.strip_edges()
	var identifier := _identifier.text.strip_edges()
	if operation != IMAGE and (namespace_name.is_empty() or (collection_name.is_empty() and operation != XML_DISCOVER)):
		_set_status("STATUS_NEED_QUERY")
		return
	if operation in [LOOKUP, XML_LOOKUP] and identifier.is_empty():
		_set_status("STATUS_NEED_ID")
		return
	var asset_path: String = %AssetPath.text.strip_edges()
	if operation == IMAGE and asset_path.is_empty():
		_set_status("STATUS_ASSET_PATH")
		return
	var parsed := QueryInput.parse(_filters.text if _filters.visible else "")
	if not parsed.ok:
		_set_status("STATUS_FILTER_ERROR", [parsed.line])
		return
	var pairs: Array = parsed.pairs
	for field: Array in [["c:show", %Projection], ["c:sort", %Sort], ["c:join", %Join], ["c:resolve", %Resolve]]:
		var value: String = field[1].text.strip_edges()
		if field[1].visible and not value.is_empty():
			pairs.append([field[0], value])
	var size_text: String = %PageSize.text.strip_edges()
	if %PageSize.visible and not size_text.is_empty() and (not size_text.is_valid_int() or size_text.to_int() < 1):
		_set_status("STATUS_PAGE_SIZE")
		return
	var page_size := size_text.to_int() if %PageSize.visible and not size_text.is_empty() else PAGE_SIZE
	_submitted = {
		"namespace": namespace_name, "collection": collection_name, "identifier": identifier,
		"pairs": pairs, "service_id": _service_id(), "operation": operation, "asset": asset_path, "page_size": page_size,
	}
	_offset = 0
	_can_advance = false
	_response = {}
	_copy_text = ""
	_record_title = ""
	_show_result_control(null)
	_request_label.text = ""
	_update_result_title()
	_open_results()
	_query_page(0)


func _query_page(start: int) -> void:
	if _request_pending or _submitted.is_empty():
		return
	var pairs: Array = _submitted.pairs.duplicate()
	if _submitted.operation in [QUERY, XML_QUERY]:
		pairs.append_array([["c:start", str(start)], ["c:limit", str(_submitted.page_size)]])
	_dismiss_keyboard()
	_set_pending(true, "STATUS_QUERYING")
	_request_label.text = ""
	_census.service_id = _submitted.service_id
	var result: Dictionary = await _run_operation(_submitted, pairs)
	_show_request(result)
	_set_pending(false)
	if not result.ok:
		_show_failure(result)
		_update_page_visibility()
		return
	_offset = start
	_show_result(result)
	_update_actions()
	_update_page_visibility()


func _run_operation(request: Dictionary, pairs: Array) -> Dictionary:
	var namespace_name: String = request.namespace
	var collection_name: String = request.collection
	var identifier: String = request.identifier
	match request.operation:
		QUERY:
			return await _census.query(namespace_name, collection_name, pairs)
		LOOKUP:
			if collection_name == "character" and _game_for(namespace_name) in [0, 1, 2]:
				return await _census.character(namespace_name, identifier, pairs)
			if namespace_name == CensusClient.MTGO and collection_name == "tournament_calendar":
				return await _census.tournament(identifier, pairs)
			return await _census.lookup(namespace_name, collection_name, identifier, pairs)
		COUNT:
			return await _census.count(namespace_name, collection_name, pairs)
		XML_QUERY, XML_COUNT:
			return await _census.collection_xml(namespace_name, collection_name, pairs, request.operation == XML_COUNT)
		XML_LOOKUP:
			return await _census.lookup_xml(namespace_name, collection_name, identifier, pairs)
		XML_DISCOVER:
			return await _census.discover_xml(namespace_name)
		IMAGE:
			return await _census.image_at(request.asset)
		_:
			return {"ok": false, "kind": "request"}


func _show_result(result: Dictionary) -> void:
	match int(_submitted.operation):
		IMAGE:
			if _decode_image(result.body, _submitted.asset):
				_show_result_control(_image)
				_copy_text = result.get("request_url", "")
				_set_status("STATUS_IMAGE")
			else:
				_set_status("STATUS_IMAGE_FORMAT")
		XML_QUERY, XML_LOOKUP, XML_COUNT, XML_DISCOVER:
			_xml.text = result.body.get_string_from_utf8()
			_copy_text = _xml.text
			_show_result_control(_xml)
			_can_advance = _submitted.operation == XML_QUERY and result.get("returned", 0) >= _submitted.page_size
			_set_status("STATUS_XML")
		COUNT:
			_show_document({"count": result.data})
			_set_status("STATUS_COUNT", [str(result.data)])
		_:
			_show_json_records(result.data)


func _show_json_records(data: Variant) -> void:
	if data == null:
		_show_document({})
		_set_status("STATUS_EMPTY")
		return
	if data is CensusClient.Character:
		var eq2: bool = _submitted.get("namespace") == CensusClient.EQ2
		_show_document(data.raw, "", false, eq2)
		_offer_record_image(data.raw)
		var name_text: String = str(data.name) if data.name != null else data.id
		_record_title = name_text
		var profile: Variant = data.raw.get("type")
		var adventure_class: Variant = profile.get("class") if profile is Dictionary and eq2 else null
		var level := tr("CHARACTER_LEVEL") % str(data.level) if data.level != null else ""
		if adventure_class is String and not adventure_class.is_empty():
			level = adventure_class if level.is_empty() else "%s · %s" % [level, adventure_class]
		_show_summary(level)
		_update_result_title()
		_set_status("STATUS_RECORD")
		return
	if data is CensusClient.Tournament:
		_show_document(data.raw)
		_offer_record_image(data.raw)
		_record_title = str(data.description) if data.description != null else data.id
		_update_result_title()
		_set_status("STATUS_RECORD")
		return
	var rows: Variant = data.get(_submitted.collection + "_list")
	_show_document(data, _submitted.collection + "_list", _submitted.operation == LOOKUP)
	var returned: Variant = data.get("returned")
	var zero_returned: bool = (returned is float or returned is int) and returned == 0
	zero_returned = zero_returned or (returned is String and returned == "0")
	if zero_returned or (rows is Array and rows.is_empty()):
		_set_status("STATUS_EMPTY")
		return
	if not rows is Array:
		_set_status("STATUS_DOCUMENT")
		return
	var count: int = int(returned) if returned is float or returned is int or returned is String else rows.size()
	_can_advance = _submitted.operation == QUERY and count >= _submitted.page_size
	if rows[0] is Dictionary:
		_offer_record_image(rows[0])
		var value: Variant = rows[0].get("name")
		if value is Dictionary:
			value = value.get(TranslationServer.get_locale().get_slice("_", 0), value.get("en", value.get("first")))
		if value is String and _submitted.operation == LOOKUP:
			_record_title = value
			_update_result_title()
	_set_status("STATUS_RETURNED", [count, _offset])


func _offer_record_image(record: Dictionary) -> void:
	var value: Variant = record.get("image_path")
	if value is String and not value.is_empty():
		_record_image_path = value
		%RecordImage.show()


func _preview_record_image() -> void:
	if _request_pending or _record_image_path.is_empty():
		return
	_set_pending(true, "STATUS_QUERYING")
	var result := await _census.image_at(_record_image_path)
	_set_pending(false)
	if not result.ok:
		_show_failure(result)
	elif _decode_image(result.body, _record_image_path):
		_image.show()
		_set_status("STATUS_RECORD_IMAGE")
	else:
		_set_status("STATUS_IMAGE_FORMAT")


func _decode_image(body: PackedByteArray, path: String) -> bool:
	var picture := Image.new()
	var filename := path.to_lower()
	var decoded := ERR_FILE_UNRECOGNIZED
	if filename.ends_with(".png"):
		decoded = picture.load_png_from_buffer(body)
	elif filename.ends_with(".jpg") or filename.ends_with(".jpeg"):
		decoded = picture.load_jpg_from_buffer(body)
	elif filename.ends_with(".webp"):
		decoded = picture.load_webp_from_buffer(body)
	if decoded != OK:
		return false
	_image.texture = ImageTexture.create_from_image(picture)
	return true


func _toggle_events() -> void:
	if _stream_open:
		_stream.stop()
		return
	var namespace_name := _game_namespace
	if namespace_name not in PLANETSIDE_NAMESPACES:
		_set_status("STATUS_EVENTS_PLATFORM")
		return
	var characters := _csv(%EventCharacters.text)
	var worlds := _csv(%EventWorlds.text)
	if characters.is_empty() and worlds.is_empty():
		_set_status("STATUS_EVENTS_FILTER")
		return
	var events := _csv(%EventNames.text)
	if events.is_empty():
		events = ["PlayerLogin"]
	_dismiss_keyboard()
	if _service_id().is_empty():
		_set_status("SERVICE_EVENTS_NEED_ID")
		return
	var result := _stream.open_subscription(_service_id(), namespace_name.get_slice(":", 0),
		characters, worlds, events, false, _fixture_stream_endpoint)
	if not result.ok:
		_show_failure(result)
		return
	_submitted = {"namespace": namespace_name, "collection": events[0], "operation": EVENTS}
	_offset = 0
	_can_advance = false
	_event_count = 0
	_copy_text = ""
	_record_title = ""
	_show_result_control(null)
	_request_label.text = "%s\n%s: %s · %s: %s" % [
		namespace_name, tr("EVENT_CHARACTERS"), ", ".join(characters), tr("EVENT_WORLDS"), ", ".join(worlds),
	]
	_update_result_title()
	_update_actions()
	_open_results()


func _on_stream_state(state: String) -> void:
	_stream_open = state != "closed"
	if _operation.selected == EVENTS:
		match state:
			"connecting": _set_status("STATUS_EVENTS_CONNECTING")
			"connected": _set_status("STATUS_EVENTS_CONNECTED")
			"closing": _set_status("STATUS_EVENTS_CLOSING")
			"closed": _set_status("STATUS_EVENTS_CLOSED")
	_update_actions()
	_update_page_visibility()


func _on_stream_failure(kind: String, code: int) -> void:
	if _operation.selected == EVENTS:
		_show_failure({"kind": kind, "code": code})


func _show_event(document: Dictionary) -> void:
	if _operation.selected != EVENTS:
		return
	# Hold the displayed record while someone is reading a section inside it.
	if _page == Page.DETAILS:
		return
	_show_document(document)
	_event_count += 1
	var frame_type: Variant = document.get("type")
	var payload: Variant = document.get("payload")
	if payload is Dictionary:
		frame_type = payload.get("event_name", frame_type)
	if frame_type is String:
		_show_summary(frame_type)
	_set_status("STATUS_EVENT_COUNT", [_event_count])
	_update_actions()


func _csv(value: String) -> Array[String]:
	var entries: Array[String] = []
	for source: String in value.split(",", false):
		var item := source.strip_edges()
		if not item.is_empty():
			entries.append(item)
	return entries


func _show_document(data: Dictionary, list_key := "", unwrap := false, profile := false) -> void:
	_response = data
	var eq2_character: bool = _game_for(_submitted.get("namespace", "")) == 0 and _submitted.get("collection") == "character"
	_tree.show_document(data, eq2_character, list_key, unwrap, profile)
	_copy_text = JSON.stringify(data, "\t", false)
	_show_result_control(_tree)


func _show_result_control(control: Control) -> void:
	_tree.visible = control == _tree
	_xml.visible = control == _xml
	_image.visible = control == _image
	_summary.text = ""
	_summary.hide()
	_record_image_path = ""
	%RecordImage.hide()


func _show_summary(summary: String) -> void:
	_summary.text = summary
	_summary.show()


func _show_request(result: Dictionary) -> void:
	var address: String = result.get("request_url", "")
	_request_label.text = address
	%OpenRequest.visible = not address.is_empty() and _page == Page.RESULTS


func _update_result_title() -> void:
	if _page == Page.DETAILS:
		_result_title.text = _tree.current_title()
	elif not _record_title.is_empty():
		_result_title.text = _record_title
	else:
		_result_title.text = tr("RESULTS")


func _dismiss_keyboard() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		focused.release_focus()


func _service_id() -> String:
	return _active_service


func _restore_service() -> void:
	var saved := ServiceAccess.remembered_id()
	if saved.is_empty():
		_page = Page.SERVICE
		ServiceAccess.configure_web_keyboard(true)
		return
	_active_service = saved
	_remember_service = true
	_service_chosen = true


func _open_service() -> void:
	if _request_pending:
		return
	_service_origin = _page
	_service_scroll = _scroll.scroll_vertical
	_service.text = _active_service
	%RememberService.button_pressed = _remember_service
	%ServiceFeedback.hide()
	_page = Page.SERVICE
	ServiceAccess.configure_web_keyboard(true)
	_update_page_visibility()
	_scroll_to(0, %Back)


func _lowercase_service_entry(text: String) -> void:
	var lowercase := text.to_lower()
	if text == lowercase:
		return
	var caret := _service.caret_column
	_service.text = lowercase
	_service.caret_column = caret


func _use_personal_service() -> void:
	var value := ServiceAccess.personal_id(_service.text)
	if value.is_empty():
		_show_service_feedback("SERVICE_INVALID")
		return
	_choose_service(value, %RememberService.button_pressed)


func _choose_service(value: String, remember: bool) -> void:
	if not ServiceAccess.remember(value if remember else ""):
		_show_service_feedback("SERVICE_STORAGE_ERROR")
		return
	if value != _active_service:
		_collection_cache.clear()
		if not _submitted.is_empty():
			_submitted["service_id"] = value
		if _stream_open:
			_stream.stop()
	_active_service = value
	_remember_service = remember
	_service_chosen = true
	_close_service()
	_discover_collections()


func _close_service() -> void:
	_dismiss_keyboard()
	_service.clear()
	ServiceAccess.configure_web_keyboard(false)
	_page = _service_origin
	_update_page_visibility()
	_scroll_to(_service_scroll, %OpenService if _page == Page.ADVANCED else %Home)


func _show_service_feedback(key: String) -> void:
	_service_feedback_key = key
	%ServiceFeedback.text = tr(key)
	%ServiceFeedback.show()


func _copy_response() -> void:
	if not _copy_text.is_empty():
		DisplayServer.clipboard_set(_copy_text)
		_set_status("STATUS_COPY_REQUESTED")


func _set_pending(pending: bool, status: String = "") -> void:
	_request_pending = pending
	for field: Control in [_namespace, _collection, _service, _filters, _identifier, %Projection,
			%Sort, %Join, %Resolve, %PageSize, %AssetPath]:
		field.set("editable", not pending)
	%OtherNamespace.disabled = pending
	_operation.disabled = pending
	_collections.disabled = pending
	_update_actions()
	if not status.is_empty():
		_set_status(status)


func _update_actions() -> void:
	_query.disabled = _request_pending
	_previous.disabled = _request_pending or _offset == 0
	_next.disabled = _request_pending or not _can_advance
	_copy.disabled = _copy_text.is_empty() or _request_pending
	%RecordImage.disabled = _request_pending
	_query.text = tr("RUN_QUERY")
	if _operation.selected == EVENTS:
		_query.text = tr("STOP_EVENTS" if _stream_open else "START_EVENTS")
	elif _operation.selected == IMAGE:
		_query.text = tr("LOAD_IMAGE")
	elif _operation.selected in [LOOKUP, XML_LOOKUP]:
		_query.text = tr("LOOKUP_RECORD")


func _show_failure(result: Dictionary) -> void:
	match result.get("kind", ""):
		"http": _set_status("STATUS_HTTP", [result.get("code", 0)])
		"census": _set_status("STATUS_CENSUS")
		"invalid_document": _set_status("STATUS_INVALID")
		"unsupported": _set_status("STATUS_UNSUPPORTED")
		"request": _set_status("STATUS_ASSET_PATH" if _operation.selected == IMAGE else "STATUS_REQUEST")
		_: _set_status("STATUS_NETWORK")


func _set_status(key: String, values: Array = []) -> void:
	_status_key = key
	_status_values = values
	_update_status_text()
	%StatusPanel.visible = _page != Page.DETAILS and (_record_title.is_empty() or key not in ["STATUS_RECORD", "STATUS_RETURNED"])


func _update_status_text() -> void:
	_status.text = tr(_status_key) if _status_values.is_empty() else tr(_status_key) % _status_values
	if _search_feedback:
		%SearchStatus.text = _status.text
		%SearchStatus.show()


func _start_debug_smoke() -> void:
	if not OS.is_debug_build():
		return
	var endpoint := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--blackclaw-smoke-url="):
			endpoint = argument.trim_prefix("--blackclaw-smoke-url=")
		elif argument.begins_with("--blackclaw-stream-url="):
			_fixture_stream_endpoint = argument.trim_prefix("--blackclaw-stream-url=")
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
