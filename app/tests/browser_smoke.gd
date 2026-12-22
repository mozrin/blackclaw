extends RefCounted
## Drives the real browser controls against the shared Census fixtures.


static func run(browser: Control) -> void:
	var error := await _exercise(browser)
	if error.is_empty():
		print("BLACKCLAW_SMOKE_PASS")
	else:
		push_error("BLACKCLAW_SMOKE_FAIL: " + error)
	if not OS.has_feature("web") and not OS.has_feature("android"):
		browser.get_tree().quit(0 if error.is_empty() else 1)


static func _exercise(browser: Control) -> String:
	var tree := browser.get_tree()
	if browser.get_node("%Version").text != "Blackclaw v%s" % ProjectSettings.get_setting("application/config/version"):
		return "sticky footer version"
	var query := browser.get_node("%Query") as Button
	var collection := browser.get_node("%Collection") as LineEdit
	var results: VBoxContainer = browser.get_node("%Results")
	browser._apply_locale(0)
	if not browser.get_node("%ServicePage").visible:
		return "first-use service ID choice"
	browser.get_node("%Home").pressed.emit()
	await tree.process_frame
	if not browser.get_node("%ServicePage").visible or not browser._collection_requests.is_empty():
		return "a service choice is required before discovery"
	var service_field := browser.get_node("%Service") as LineEdit
	if service_field.secret or service_field.virtual_keyboard_type != LineEdit.KEYBOARD_TYPE_DEFAULT:
		return "service ID uses visible text entry"
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available() \
			and not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return "the Web preset enables the mobile keyboard"
	service_field.text = "bad/ID"
	browser.get_node("%UsePersonalService").pressed.emit()
	if not browser.get_node("%ServiceFeedback").visible or browser._service_chosen:
		return "invalid service ID remains on setup"
	service_field.text = "S:BlackclawFixture"
	service_field.text_changed.emit(service_field.text)
	if service_field.text != "s:blackclawfixture":
		return "service ID is lowercase while editing"
	browser.get_node("%RememberService").button_pressed = true
	browser.get_node("%UsePersonalService").pressed.emit()
	if browser._service_id() != "blackclawfixture" or browser.ServiceAccess.remembered_id() != "blackclawfixture":
		return "remembered service ID"
	var bar := browser.get_node("%GameBar") as Control
	var heading := browser.get_node("%GameBarTitle") as Label
	var header := browser.get_node("%Brand").get_parent().get_parent() as Control
	var viewport := browser.get_node("%Viewport") as ScrollContainer
	var copyright := browser.get_node("%Copyright") as LinkButton
	await tree.process_frame
	if bar.visible or browser.get_node("%QueryPanel").visible or viewport.visible:
		return "home uses a fixed game chooser outside the scroll container"
	if not _home_fills_screen(browser):
		return "four equal cards fill the home grid and keep Other visible"
	if not browser._collection_requests.is_empty():
		return "home waits for a game selection before discovery"
	_choose_game(browser, 1)
	var personal_key := ["ps2:v2", "blackclawfixture"]
	var service_deadline := Time.get_ticks_msec() + 9000
	while not browser._collection_cache.has(personal_key) and Time.get_ticks_msec() < service_deadline:
		await tree.process_frame
	if not browser._collection_cache.has(personal_key):
		return "discovery uses the chosen service ID"
	var personal: Dictionary = await browser._census.lookup("ps2:v2", "item", "80")
	if not personal.ok or not personal.request_url.contains("s:[service-id]") or personal.request_url.contains("blackclawfixture"):
		return "personal service ID is redacted"
	browser.get_node("%AdvancedToggle").pressed.emit()
	browser.get_node("%OpenService").pressed.emit()
	browser.get_node("%ContinueWithoutService").pressed.emit()
	browser.get_node("%Back").pressed.emit()
	if not browser._service_id().is_empty() or not browser.ServiceAccess.remembered_id().is_empty():
		return "continuing without an ID clears the stored personal ID"
	var collection_button := browser.get_node("%Collections") as Button
	var collections := browser.get_node("%CollectionPicker") as VBoxContainer
	if browser.get_node("%NamespacePage").visible or collection.visible:
		return "preset fields should not be duplicated"
	collection_button.pressed.emit()
	var deadline := Time.get_ticks_msec() + 8000
	while not _has_choice(collections, "Characters") and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	if not _pick(collections, "Characters") or not _has_choice(collections, "Choose Characters"):
		return "collection discovery and Characters family"
	var character_choice := _find_choice(collections, "Choose Characters")
	var info := character_choice.get_parent().get_child(1) as Button
	info.pressed.emit()
	if not _has_label_fragment(collections, "Census name: character", true):
		return "inline help explains the exact Census identifier"
	if not _pick(collections, "Items") or not _has_choice(collections, "characters_item_stat"):
		return "deeper collection hierarchy"
	browser.get_node("%Back").pressed.emit()
	if not _pick(collections, "Choose Characters") or collection.text != "character" or collection.visible:
		return "select exact base collection from its family"
	browser.get_node("%Home").pressed.emit()
	for index: int in 4:
		_choose_game(browser, index)
		await tree.process_frame
		if not bar.visible or browser.get_node("%HomePage").visible or browser.get_node("%Games").is_visible_in_tree():
			return "game opens its own screen"
		if absf(bar.position.y - header.size.y) > 1.0 or absf(bar.size.y - header.size.y * 0.5) > 3.0:
			return "compact secondary game bar under the main header"
		if index == 0 and heading.text != "EverQuest II":
			return "EverQuest II title in sticky game bar"
		var saved_position := bar.global_position
		viewport.scroll_vertical = 150
		if not bar.global_position.is_equal_approx(saved_position):
			return "game bar stays fixed while scrolling"
		browser.get_node("%ExampleID").pressed.emit()
		if index == 0 and browser.get_node("%Identifier").text != "502511604703":
			return "EverQuest II sample uses Mozrin on Maj’Dul"
		if not await _idle(tree, query) or not results.visible:
			return "guided lookup %d" % index
		if index == 0 and browser._response.get("id") != "9007199254740993":
			return "typed EQ2 identifier precision"
		if index == 0:
			var equipment_error := await _exercise_equipment(browser, results)
			if not equipment_error.is_empty():
				return equipment_error
			var language_error := await _exercise_localized_advancements(browser, results)
			if not language_error.is_empty():
				return language_error
			var relationship_error := await _exercise_last_killer(browser, results, query)
			if not relationship_error.is_empty():
				return relationship_error
		browser.get_node("%Home").pressed.emit()
		if bar.visible or not browser.get_node("%HomePage").visible or not browser.get_node("%Home").is_visible_in_tree():
			return "sticky Home navigation"
	browser.get_node("%Games").game_selected.emit(1)
	if not browser.get_node("%PlatformPage").visible or heading.text != "PlanetSide 2":
		return "PlanetSide platform chooser"
	for pair: Array in [["%PlatformUS", "ps2ps4us:v2", "PlayStation US"],
			["%PlatformEU", "ps2ps4eu:v2", "PlayStation EU"]]:
		browser.get_node(pair[0]).pressed.emit()
		if browser._game_namespace != pair[1] or not heading.text.ends_with(pair[2]):
			return "distinct PlanetSide platform namespace"
		browser.get_node("%Back").pressed.emit()
		if not browser.get_node("%PlatformPage").visible:
			return "Back to platform chooser"
	_open_namespace(browser, "future:v3")
	collection_button.pressed.emit()
	if not _pick(collections, "Other"):
		return "switch to arbitrary collection"
	collection.text = "future.collection"
	browser.get_node("%AdvancedToggle").pressed.emit()
	if not browser.get_node("%AdvancedPage").visible or browser.get_node("%QueryPanel").visible:
		return "advanced full-page navigation"
	browser.get_node("%Back").pressed.emit()
	if browser.get_node("%AdvancedPage").visible or not browser.get_node("%QueryPanel").visible:
		return "advanced Back navigation"
	browser.get_node("%Filters").text = "name=A+B & C"
	browser.get_node("%PageSize").text = "1"
	browser.get_node("%Projection").text = "id,children"
	browser.get_node("%Sort").text = "id:-1"
	browser.get_node("%Join").text = "parent^list:1"
	browser.get_node("%Resolve").text = "parent"
	query.pressed.emit()
	if not await _idle(tree, query) or browser._response.is_empty():
		return "advanced dynamic collection query"
	var rows: Array = browser._response["future.collection_list"]
	if rows[0].id != "9007199254740993" or rows[0].children[0].id != "9007199254740997":
		return "nested identifier precision"
	if not rows[0].has("optional") or rows[0].optional != null or rows[0].has("absent"):
		return "null and absent response fields"
	if rows[0].joined.sources.size() != 2:
		return "joined data lost"
	var address: String = browser.get_node("%Request").text
	if address.contains("/s:") or not address.contains("name=A%2BB%20%26%20C"):
		return "effective query without a service ID"
	browser.get_node("%OpenRequest").pressed.emit()
	if not browser.get_node("%RequestPage").visible or browser.get_node("%ResultPanel").visible:
		return "search details page"
	browser.get_node("%Back").pressed.emit()
	_open_field(results, "Matching records")
	var first_entry := _open_field(results, "Entry 1")
	if not first_entry or results.at_root() or browser.get_node("%Summary").visible:
		return "full-page record drilldown"
	if not _has_label(results, "9007199254740993"):
		return "exact ID on record details page"
	var drilldown_error := _exercise_collection_drilldown(browser, results)
	if not drilldown_error.is_empty():
		return drilldown_error
	if not _open_field(results, "Children") or not _open_field(results, "Nested"):
		return "nested record drilldown"
	if not _has_label(results, "9007199254740997"):
		return "exact ID on nested details page"
	browser.get_node("%Back").pressed.emit()
	browser.get_node("%Back").pressed.emit()
	browser.get_node("%Back").pressed.emit()
	if browser.get_node("%ResultTitle").text != "Matching records":
		return "Back to results list"
	browser.get_node("%Back").pressed.emit()
	browser.get_node("%Copy").pressed.emit()
	if browser._status_key != "STATUS_COPY_REQUESTED":
		return "copy control"

	var next := browser.get_node("%Next") as Button
	next.pressed.emit()
	if not await _idle(tree, query) or browser._offset != 1:
		return "pagination offset"
	next.pressed.emit()
	if not await _idle(tree, query) or browser._status_key != "STATUS_EMPTY":
		return "empty page status"

	_select(browser, browser.COUNT)
	query.pressed.emit()
	if not await _idle(tree, query) or browser._response.get("count") != 1:
		return "supported count"
	collection.text = "unsupported-string"
	query.pressed.emit()
	if not await _idle(tree, query) or browser._status_key != "STATUS_UNSUPPORTED":
		return "unsupported count"

	browser.get_node("%Home").pressed.emit()
	_choose_game(browser, 1)
	_select(browser, browser.XML_QUERY)
	collection.text = "faction"
	query.pressed.emit()
	if not await _idle(tree, query) or not browser.get_node("%RawText").text.contains("faction_list"):
		return "XML display"
	_open_namespace(browser, "upstream-error")
	_select(browser, browser.XML_QUERY)
	collection.text = "faction"
	query.pressed.emit()
	if not await _idle(tree, query) or browser._status_key != "STATUS_CENSUS":
		return "HTTP 200 Census XML error"

	for pair: Array in [["upstream-error", "STATUS_CENSUS"], ["unavailable", "STATUS_HTTP"]]:
		_open_namespace(browser, pair[0])
		collection.text = "faction"
		query.pressed.emit()
		if not await _idle(tree, query) or browser._status_key != pair[1]:
			return "Census and HTTP errors should be distinct"

	_select(browser, browser.IMAGE)
	browser.get_node("%AssetPath").text = "/files/ps2/images/static/5391.png"
	query.pressed.emit()
	if not await _idle(tree, query) or browser.get_node("%ResultImage").texture == null:
		return "public asset preview"

	if not browser._fixture_stream_endpoint.is_empty():
		browser.get_node("%Home").pressed.emit()
		_choose_game(browser, 1)
		_select(browser, browser.EVENTS)
		browser.get_node("%AdvancedToggle").pressed.emit()
		browser.get_node("%OpenService").pressed.emit()
		service_field.text = "BlackclawFixture"
		browser.get_node("%UsePersonalService").pressed.emit()
		browser.get_node("%Back").pressed.emit()
		browser.get_node("%EventCharacters").text = "9007199254740997"
		query.pressed.emit()
		var stream_deadline := Time.get_ticks_msec() + 6000
		while browser._event_count < 3 and Time.get_ticks_msec() < stream_deadline:
			await tree.process_frame
		if browser._response.get("payload", {}).get("character_id") != "9007199254740997":
			return "scoped WebSocket subscription and exact payload"
		query.pressed.emit()

	var languages := browser.get_node("%Languages") as Button
	var choices := browser.get_node("%LanguageList") as VBoxContainer
	if choices.get_child_count() != 23 or not languages.text.is_empty() or languages.icon == null:
		return "23-language globe picker"
	for option: Array in [["pt_BR", "Portuguese"], ["tlh", "Klingon"], ["qgv", "Vulcan"], ["qya", "Elvish"]]:
		var index: int = browser.LANGUAGES.keys().find(option[0])
		if index < 0 or choices.get_child(index).text != option[1]:
			return "simplified language name " + option[1]
	browser.get_node("%Home").pressed.emit()
	_choose_game(browser, 0)
	for index: int in choices.get_child_count():
		languages.pressed.emit()
		if not choices.is_visible_in_tree() or bar.visible:
			return "language picker opens as a page"
		var button: Button = choices.get_child(index)
		button.pressed.emit()
		await tree.process_frame
		var expected: String = browser.LANGUAGES.keys()[index]
		if choices.is_visible_in_tree() or not bar.visible or not button.button_pressed:
			return "language selection returns to the game and marks its choice"
		if TranslationServer.get_locale() != expected or browser.tr("FIELD_DATABASE_ID_HELP") == "FIELD_DATABASE_ID_HELP":
			return "locale activation and catalog " + expected
		if expected != "en" and browser.tr("CENSUS_FIELD_KEY") == "Census key":
			return "Census key caption uses the selected catalog " + expected
		copyright.pressed.emit()
		await tree.process_frame
		var credits := browser.get_node("%CreditsPage") as VBoxContainer
		if not credits.visible or bar.visible or browser.tr("CREDITS_TITLE") == "CREDITS_TITLE":
			return "localized credits page " + expected
		if credits.get_combined_minimum_size().x > browser.size.x:
			return "credits fits current viewport " + expected
		browser.get_node("%Back").pressed.emit()
		if not bar.visible or credits.visible:
			return "credits Back returns to game " + expected
		await tree.process_frame
		if not copyright.has_focus():
			return "credits Back restores footer focus " + expected
		var footer_font := copyright.get_theme_font("font") as FontVariation
		var footer_focus := copyright.get_theme_stylebox("focus") as StyleBoxFlat
		if copyright.underline != LinkButton.UNDERLINE_MODE_NEVER or footer_font == null or footer_focus == null:
			return "copyright has a separate focus outline without an underline"
		if footer_font.spacing_top != 0 or footer_font.spacing_bottom != 0 or footer_focus.expand_margin_bottom <= 0:
			return "copyright focus outline has clearance from the text"
		if browser.is_layout_rtl() != (expected == "ar"):
			return "locale direction " + expected
	languages.pressed.emit()
	choices.get_child(0).pressed.emit()
	return ""


static func _exercise_collection_drilldown(browser: Control, results: VBoxContainer) -> String:
	var origin: String = results.current_title()
	if not _open_field(results, "Empty Branch") or results.current_title() != origin:
		return "empty descendants cannot open a detail page"
	var focus := browser.get_viewport().gui_get_focus_owner()
	if focus == null or focus.accessibility_name != "Empty Branch":
		return "empty object highlights without offering details"
	if not _open_field(results, "Mixed Branch") or results.current_title() != "Mixed Branch":
		return "a collection containing data opens"
	if not _open_field(results, "Entry 1") or results.current_title() != "Mixed Branch":
		return "empty collection member stays on the collection page"
	if not _open_field(results, "Entry 2") or not _open_field(results, "Values"):
		return "nested data-bearing object and collection both open"
	if not _has_label(results, "0") or not _has_label(results, browser.tr("NO")):
		return "zero and false are preserved as data"
	for level in 3:
		browser.get_node("%Back").pressed.emit()
	if results.current_title() != origin:
		return "Back restores the originating record"
	return ""


static func _exercise_equipment(browser: Control, results: VBoxContainer) -> String:
	var tree := browser.get_tree()
	var back: Button = browser.get_node("%Back")
	var bar: Control = browser.get_node("%CharacterBar")
	var heading: Label = browser.get_node("%CharacterSection")
	var title: Label = browser.get_node("%ResultTitle")
	var viewport: ScrollContainer = browser.get_node("%Viewport")
	if not bar.visible or browser.get_node("%Brand").text != "Blackclaw EQ2":
		return "EQ2 profile uses the game title and pinned character bar"
	if browser.get_node("%CharacterContext").text != "Fixture · Example" or not _has_label(results, "16729732890"):
		return "profile shows the Census server and exact health"
	if not _open_field(results, "Equipment") or not results.on_equipment_grid() or title.visible:
		return "Equipment opens a grid without a duplicate page heading"
	await tree.process_frame
	if not heading.is_visible_in_tree() or heading.text != "EQUIPMENT" or viewport.is_ancestor_of(bar):
		return "section label lives in the pinned character bar"
	var appearance_tab: Button = results.get_child(0).get_node("Appearance")
	var appearance_label: Label = appearance_tab.get_child(0)
	if appearance_label.text != "Appearance" or appearance_label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
		return "the full Appearance tab label remains visible"
	if appearance_label.get_line_count() != 1 or appearance_label.size.y > appearance_tab.size.y:
		return "Appearance fits the tested viewport"
	var drawer: Control = browser.get_node("%CharacterDrawer")
	var sections: Button = results.get_child(0).get_node("CharacterSections")
	var stats: Button = results.get_child(0).get_node("CharacterStats")
	sections.pressed.emit()
	if not drawer.visible or not _find_choice(drawer._sections, "Equipment"):
		return "the left drawer exposes the character sections"
	back.pressed.emit()
	if drawer.visible or not sections.has_focus() or not results.on_equipment_grid():
		return "Back closes the left drawer and restores focus on the grid"
	stats.pressed.emit()
	if not drawer.visible or not _has_label(drawer, "Health") or drawer._sections.visible:
		return "the right drawer displays character stats"
	if browser.get_node("%SafeArea").scroll != drawer.drawer_scroll:
		return "touch scrolling is sent to the open drawer"
	if not _open_field(drawer._stats, "Health") or not _has_label(drawer, "16729732890"):
		return "stats drill-down stays inside the drawer"
	back.pressed.emit()
	if not drawer.visible or not drawer._stats.at_root():
		return "Back unwinds the stat group before closing the right drawer"
	back.pressed.emit()
	if drawer.visible or not stats.has_focus() or browser.get_node("%SafeArea").scroll != viewport:
		return "closing the right drawer restores grid scrolling and focus"
	var deadline := Time.get_ticks_msec() + 6000
	var grid: Container = results.get_child(1)
	while grid.get_child(0).accessibility_name != "Primary + Secondary" and Time.get_ticks_msec() < deadline:
		await tree.process_frame
		grid = results.get_child(1)
	var primary: Button = grid.get_child(0)
	if primary.accessibility_name != "Primary + Secondary":
		return "a confirmed two-handed weapon joins Primary and Secondary"
	await tree.process_frame
	var head: Button = grid.get_child(3)
	var chest: Button = grid.get_child(4)
	if head.accessibility_name != "Head" or not head.disabled:
		return "an unoccupied slot is labeled and does not open item details"
	if not primary.tooltip_text.contains("Fixture Staff of Balance"):
		return "the joined tile previews the weapon"
	if not is_equal_approx(primary.position.x, head.position.x) or not is_equal_approx(primary.get_rect().end.x, chest.get_rect().end.x):
		return "the joined tile spans exactly the first two equipment columns"
	for column in 2:
		var above: Button = grid.get_child(1 + column)
		var below: Button = grid.get_child(5 + column)
		if not is_equal_approx(above.position.x, below.position.x) or not is_equal_approx(above.size.x, below.size.x):
			return "ranged and ammo line up with the columns below"
	var caption_error := _exercise_equipment_captions(grid)
	if not caption_error.is_empty():
		return caption_error
	primary.pressed.emit()
	deadline = Time.get_ticks_msec() + 6000
	while not _has_label(results, "130") and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	if drawer.visible or results.on_equipment_grid() or title.text != "Fixture Staff of Balance" or not _has_label(results, "130"):
		return "tap opens the equipment item's Census details"
	back.pressed.emit()
	await tree.process_frame
	await tree.process_frame
	var restored := browser.get_viewport().gui_get_focus_owner()
	if not results.on_equipment_grid() or restored == null or restored.accessibility_name != "Primary + Secondary":
		return "item Back restores the equipment slot and focus"
	var unidentified: Button = _equipment_tile(results.get_child(1), "Ear · Right")
	unidentified.pressed.emit()
	if not _has_label(results, "9007199254740998") or not _has_label(results, "Ear · Right"):
		return "unavailable item details retain the exact ID from the character"
	back.pressed.emit()
	var appearance: Button = results.get_child(0).get_node("Appearance")
	appearance.pressed.emit()
	grid = results.get_child(1)
	if grid.get_child_count() != 8:
		return "appearance shows its separate slot list"
	var main_hand := grid.get_child(0) as Button
	var off_hand := grid.get_child(1) as Button
	if main_hand.accessibility_name != "Primary" or off_hand.accessibility_name != "Secondary":
		return "a one-handed weapon and its off-hand item have separate controls"
	await tree.process_frame
	if not is_equal_approx(main_hand.position.y, off_hand.position.y):
		return "Primary and Secondary share one row"
	for column in 4:
		var above: Button = grid.get_child(column)
		var below: Button = grid.get_child(4 + column)
		if not is_equal_approx(above.position.x, below.position.x) or not is_equal_approx(above.size.x, below.size.x):
			return "all four unmerged weapon positions line up with the next row"
	browser._apply_locale(browser.LANGUAGES.keys().find("ar"))
	browser._update_language_text()
	if heading.text != browser.tr("FIELD_EQUIPMENT") or not bar.is_layout_rtl():
		return "equipment bar is localized and mirrored in Arabic"
	browser._apply_locale(0)
	browser._update_language_text()
	back.pressed.emit()
	if not _open_field(results, "Raw data") or not _open_field(results, "Equipment"):
		return "profile exposes the original Census record"
	if results.on_equipment_grid() or not _has_label(results, "Census key · equipmentslot_list"):
		return "raw equipment retains its exact Census key"
	back.pressed.emit()
	back.pressed.emit()
	return ""


static func _equipment_tile(grid: Container, name: String) -> Button:
	for tile: Button in grid.get_children():
		if tile.accessibility_name == name:
			return tile
	return null


static func _exercise_equipment_captions(grid: Container) -> String:
	for name: String in ["Ear", "Finger", "Wrist"]:
		for side: String in ["Left", "Right"]:
			var tile := _equipment_tile(grid, "%s · %s" % [name, side])
			if tile == null:
				return "paired slots have distinct accessibility names"
			var caption: Label = tile.get_node("SlotCaption")
			if caption.text != "%s\n%s" % [name, side] or caption.get_visible_line_count() != 2:
				return "both lines of each paired-slot caption are visible"
	for name: String in ["Mount Adornment", "Mount Armor", "Event Slot", "Primary + Secondary"]:
		var tile := _equipment_tile(grid, name)
		var label: Label = tile.get_node("SlotCaption")
		if label.get_line_count() != label.get_visible_line_count() or label.get_rect().end.y > tile.size.y + 0.5:
			return "full equipment captions fit their tiles"
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		for word: String in name.split(" ", false):
			if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > label.size.x + 1.0:
				return "an equipment caption word must fit without splitting"
	return ""


static func _exercise_localized_advancements(browser: Control, results: VBoxContainer) -> String:
	var title := browser.tr("FIELD_ALTERNATE_ADVANCEMENTS")
	if not _open_field(results, title) or not _has_label(results, "alternateadvancements"):
		return "object displays its exact key as data"
	if not _open_field(results, title) or not _has_label(results, "Census key · alternateadvancement_list"):
		return "advancement collection displays its exact key under the translated heading"
	var end := Time.get_ticks_msec() + 6000
	var advancement := "Magician's Aptitude"
	while not _has_label(results, advancement) and Time.get_ticks_msec() < end:
		await browser.get_tree().process_frame
	if not _open_field(results, advancement) or not _has_label(results, "Advancement tree ID"):
		return "advancement entries use the names from Census and readable field labels"
	browser._apply_locale(1)
	browser._update_language_text()
	if not _has_label(results, "รหัสผังความก้าวหน้า") or not _has_label(results, "คีย์ Census · treeID"):
		return "Thai translates the field label and preserves the Census key"
	if results.current_title() != advancement:
		return "changing language preserves the English game data"
	browser._apply_locale(0)
	browser._update_language_text()
	for level in 3:
		browser.get_node("%Back").pressed.emit()
	return ""


static func _exercise_last_killer(browser: Control, results: VBoxContainer, query: Button) -> String:
	var tree := browser.get_tree()
	var back: Button = browser.get_node("%Back")
	var pvp_title := browser.tr("FIELD_PVP")
	var killer_title := browser.tr("FIELD_LAST_KILLER")
	if not _open_field(results, pvp_title) or not _open_field(results, killer_title):
		return "unrecorded Last killer remains selectable"
	if (
		browser.get_node("%ResultTitle").text != pvp_title
		or not _has_label(results, browser.tr("STATUS_NO_LAST_KILLER"))
	):
		return "unrecorded Last killer stays on the original page"
	var focus := browser.get_viewport().gui_get_focus_owner()
	if focus == null or focus.accessibility_name != killer_title:
		return "unrecorded Last killer highlights without offering details"

	for source in ["last-killer-source", "last-killer-unavailable"]:
		browser.get_node("%Home").pressed.emit()
		_choose_game(browser, 0)
		browser.get_node("%Identifier").text = source
		query.pressed.emit()
		if not await _idle(tree, query):
			return "Last killer source query"
		if not _open_field(results, pvp_title) or not _open_field(results, killer_title):
			return "recorded Last killer is selectable"
		if browser.get_node("%ResultTitle").text != pvp_title:
			return "Last killer waits for a record before navigating"
		var origin: Dictionary = results._pages.back()
		var end := Time.get_ticks_msec() + 6000
		while origin.reference_messages.values().has("STATUS_QUERYING") and Time.get_ticks_msec() < end:
			await tree.process_frame
		if source == "last-killer-source":
			if not _open_field(results, browser.tr("FIELD_NAME")) or not _has_label(results, "Killer Fixture"):
				return "Last killer opens the related character from the SDK"
			back.pressed.emit()
			back.pressed.emit()
			await tree.process_frame
			focus = browser.get_viewport().gui_get_focus_owner()
			if focus == null or not focus.accessibility_name.begins_with(killer_title + "."):
				return "Last killer Back restores focus"
		else:
			if not _has_label(results, browser.tr("STATUS_LINKED_CHARACTER_UNAVAILABLE")):
				return "Last killer explains an unavailable record inline"
			if not _open_field(results, killer_title):
				return "unavailable Last killer remains selectable"
			focus = browser.get_viewport().gui_get_focus_owner()
			if focus == null or focus.accessibility_name != killer_title:
				return "unavailable Last killer highlights without offering details"
		if browser.get_node("%ResultTitle").text != pvp_title or not browser._response.has("pvp"):
			return "Last killer preserves the source PvP data"
	return ""


static func _home_fills_screen(browser: Control) -> bool:
	var home: Control = browser.get_node("%HomePage")
	var gallery: GridContainer = browser.get_node("%Games")
	var other: Control = browser.get_node("%OtherNamespace")
	if not home.is_visible_in_tree() or not gallery.is_visible_in_tree() or not other.is_visible_in_tree():
		return false
	if gallery.get_child_count() != 4:
		return false
	var first := (gallery.get_child(0) as Button).get_global_rect()
	var occupied := first
	for child: Button in gallery.get_children():
		var rect := child.get_global_rect()
		if absf(rect.size.x - first.size.x) > 1.0 or absf(rect.size.y - first.size.y) > 1.0:
			return false
		occupied = occupied.merge(rect)
	var grid := gallery.get_global_rect()
	var frame := home.get_global_rect()
	var custom_source := other.get_global_rect()
	return occupied.position.distance_to(grid.position) <= 1.0 \
		and occupied.end.distance_to(grid.end) <= 2.0 \
		and frame.encloses(custom_source) \
		and absf(grid.end.y + 8.0 - custom_source.position.y) <= 1.0 \
		and absf(frame.end.y - custom_source.end.y - 8.0) <= 1.0


static func _choose_game(browser: Control, index: int) -> void:
	browser.get_node("%Games").game_selected.emit(index)
	if index == 1:
		browser.get_node("%PlatformPC").pressed.emit()


static func _open_namespace(browser: Control, namespace_name: String) -> void:
	browser.get_node("%Home").pressed.emit()
	browser.get_node("%OtherNamespace").pressed.emit()
	var field := browser.get_node("%Namespace") as LineEdit
	field.text = namespace_name
	field.text_submitted.emit(namespace_name)


static func _has_choice(picker: VBoxContainer, title: String) -> bool:
	return _find_choice(picker, title) != null


static func _pick(picker: VBoxContainer, title: String) -> bool:
	var button := _find_choice(picker, title)
	if button == null:
		return false
	button.pressed.emit()
	return true


static func _find_choice(parent: Node, title: String) -> Button:
	for child: Node in parent.get_children():
		if child is Button and child.text.begins_with(title):
			return child
		if child is HBoxContainer:
			var button := _find_choice(child, title)
			if button != null:
				return button
	return null


static func _open_field(results: VBoxContainer, title: String) -> bool:
	for row: Node in results.get_children():
		for child: Node in row.get_children():
			if child is Button and (
				child.accessibility_name == title or child.accessibility_name.begins_with(title + ".")
			):
				child.pressed.emit()
				return true
	return false


static func _has_label(parent: Node, value: String) -> bool:
	for node: Node in parent.get_children():
		if node is Label and node.text == value:
			return true
		if _has_label(node, value):
			return true
	return false


static func _has_label_fragment(parent: Node, value: String, visible: bool) -> bool:
	for child: Node in parent.get_children():
		if child is Label and child.visible == visible and child.text.contains(value):
			return true
		if _has_label_fragment(child, value, visible):
			return true
	return false


static func _select(browser: Control, mode: int) -> void:
	var operation := browser.get_node("%Operation") as OptionButton
	operation.select(mode)
	operation.item_selected.emit(mode)


static func _idle(tree: SceneTree, button: Button) -> bool:
	var end := Time.get_ticks_msec() + 18000
	while button.disabled and Time.get_ticks_msec() < end:
		await tree.process_frame
	return not button.disabled
