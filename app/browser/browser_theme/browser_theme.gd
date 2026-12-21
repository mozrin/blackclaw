extends RefCounted
## Creates the shared visual styles used by the Census browser.

const SURFACE := Color("#131f2b")
const INPUT := Color("#0e1822")
const OUTLINE := Color("#344a59")
const TEXT := Color("#edf4f8")
const MUTED := Color("#adc0cb")
const ACCENT := Color("#78e3bd")
const FOCUS := Color("#b2f5dc")
const THAI := preload("res://fonts/noto_sans_thai.ttf")
const ARABIC := preload("res://fonts/noto_sans_arabic.ttf")


static func create() -> Theme:
	var result := Theme.new()
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.fallbacks.assign([THAI, ARABIC])
	result.default_font = font
	result.default_font_size = 16
	result.set_color("font_color", "Label", TEXT)
	for kind: String in ["Button", "OptionButton"]:
		result.set_font_size("font_size", kind, 16)
		result.set_color("font_color", kind, TEXT)
		result.set_color("font_hover_color", kind, TEXT)
		result.set_color("font_disabled_color", kind, Color("#93a5b2"))
		result.set_stylebox("normal", kind, _box(Color("#203443"), OUTLINE))
		result.set_stylebox("hover", kind, _box(Color("#294b5a"), ACCENT))
		result.set_stylebox("pressed", kind, _box(Color("#325768"), ACCENT))
		result.set_stylebox("disabled", kind, _box(SURFACE, OUTLINE))
		result.set_stylebox("focus", kind, _outline())
	for kind: String in ["LineEdit", "TextEdit"]:
		result.set_color("font_color", kind, TEXT)
		result.set_color("font_placeholder_color", kind, MUTED)
		result.set_color("caret_color", kind, ACCENT)
		result.set_stylebox("normal", kind, _box(INPUT, OUTLINE))
		result.set_stylebox("focus", kind, _outline())
	result.set_stylebox("panel", "PanelContainer", _box(SURFACE, OUTLINE, 16))
	result.set_color("font_color", "Tree", TEXT)
	result.set_color("guide_color", "Tree", OUTLINE)
	result.set_stylebox("panel", "Tree", _box(INPUT, OUTLINE))
	result.set_stylebox("focus", "Tree", _outline())
	result.set_type_variation("PrimaryAction", "Button")
	result.set_color("font_color", "PrimaryAction", Color("#102820"))
	result.set_color("font_hover_color", "PrimaryAction", Color("#102820"))
	result.set_color("font_pressed_color", "PrimaryAction", Color("#102820"))
	result.set_stylebox("normal", "PrimaryAction", _box(ACCENT, ACCENT))
	result.set_stylebox("hover", "PrimaryAction", _box(FOCUS, FOCUS))
	result.set_stylebox("pressed", "PrimaryAction", _box(Color("#60cba5"), ACCENT))
	result.set_type_variation("SecondaryText", "Label")
	result.set_color("font_color", "SecondaryText", MUTED)
	result.set_font_size("font_size", "SecondaryText", 14)
	return result


static func _box(background: Color, edge: Color, padding: int = 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	return box


static func _outline() -> StyleBoxFlat:
	var box := _box(Color.TRANSPARENT, FOCUS, 0)
	box.set_border_width_all(2)
	return box
