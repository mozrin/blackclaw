extends VBoxContainer
## Shows localized acknowledgements and opens primary sources from the credits page.

const CREDITS := [
	["CREDITS_PROJECT", "CREDITS_PROJECT_TEXT", [
		["Blackclaw · GitHub", "https://github.com/mozrin/blackclaw/graphs/contributors"],
	]],
	["CREDITS_DAYBREAK", "CREDITS_DAYBREAK_TEXT", [
		["Daybreak Census", "https://census.daybreakgames.com/"],
		["EverQuest II", "https://www.daybreakgames.com/press/eq2/screenshots"],
		["PlanetSide 2", "https://www.daybreakgames.com/press/ps2/screenshots"],
		["DC Universe Online", "https://www.dcuniverseonline.com/"],
		["Magic Online", "https://www.mtgo.com/eula"],
	]],
	["CREDITS_ART", "CREDITS_ART_TEXT", [
		["CREDITS_ART_SOURCES", "https://github.com/mozrin/blackclaw/tree/develop/app/browser/game_gallery"],
	]],
	["CREDITS_LANGUAGES", "CREDITS_LANGUAGES_TEXT", [
		["Klingon Language Institute", "https://www.kli.org/"],
		["Vulcan Language Institute", "https://vli.surak.nu/intro.php"],
		["Tolkien Estate", "https://www.tolkienestate.com/scholarship/carl-hostetter-tolkiens-invented-languages/"],
		["Eldamo", "https://eldamo.org/"],
		["Eldamo · CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"],
	]],
	["CREDITS_SOFTWARE", "CREDITS_SOFTWARE_TEXT", [
		["Godot Engine · MIT", "https://godotengine.org/license/"],
		["CREDITS_ENGINE_NOTICES", "https://github.com/godotengine/godot/blob/ed1daf0bf/COPYRIGHT.txt"],
		["CREDITS_FONT_NOTICES", "https://github.com/mozrin/blackclaw/tree/develop/app/fonts"],
	]],
]


func _ready() -> void:
	for entry: Array in CREDITS:
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 6)
		add_child(section)
		_add_label(section, entry[0], &"RecordField")
		_add_label(section, entry[1], &"SecondaryText")
		for reference: Array in entry[2]:
			var link := LinkButton.new()
			link.text = reference[0]
			link.uri = reference[1]
			link.custom_minimum_size.y = 44
			link.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			section.add_child(link)


func _add_label(parent: Control, text: String, style: StringName) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
