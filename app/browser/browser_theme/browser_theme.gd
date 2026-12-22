extends RefCounted
## Creates a high-contrast interface theme using the selected game's accent.

const INK := Color("#0c1220")
const SURFACE := Color("#141e30")
const INPUT := Color("#0d1727")
const OUTLINE := Color("#35435b")
const TEXT := Color("#f1f5fd")
const MUTED := Color("#bac7da")
const THAI := preload("res://fonts/noto_sans_thai.ttf")
const ARABIC := preload("res://fonts/noto_sans_arabic.ttf")


static var _drawer_icons: Dictionary = {}


static func drawer_icon(stats: bool) -> Texture2D:
	if _drawer_icons.has(stats):
		return _drawer_icons[stats]
	var icon := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	var marks := [Rect2i(2, 4, 16, 2), Rect2i(2, 9, 16, 2), Rect2i(2, 14, 16, 2)]
	if stats:
		marks = [Rect2i(2, 12, 4, 6), Rect2i(8, 7, 4, 11), Rect2i(14, 2, 4, 16)]
	for mark: Rect2i in marks:
		icon.fill_rect(mark, TEXT)
	var texture := ImageTexture.create_from_image(icon)
	_drawer_icons[stats] = texture
	return texture


static func create(accent: Color) -> Theme:
	var result := Theme.new()
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.spacing_top = -6
	font.spacing_bottom = -5
	font.fallbacks.assign([THAI, ARABIC])
	font.fallbacks.append(preload("res://fonts/noto_sans_bengali.ttf"))
	font.fallbacks.append(preload("res://fonts/noto_sans_devanagari.ttf"))
	font.fallbacks.append(preload("res://fonts/noto_sans_khmer.ttf"))
	font.fallbacks.append(preload("res://fonts/noto_sans_lao.ttf"))
	font.fallbacks.append(preload("res://fonts/noto_sans_myanmar.ttf"))
	font.fallbacks.append(preload("res://fonts/noto_sans_cjk.otf"))
	result.default_font = font
	result.default_font_size = 16
	result.set_color("font_color", "Label", TEXT)
	var focus := _box(Color.TRANSPARENT, accent.lightened(0.22), 0)
	focus.set_border_width_all(2)
	for kind: String in ["Button", "OptionButton", "MenuButton"]:
		result.set_color("font_color", kind, TEXT)
		result.set_color("font_hover_color", kind, TEXT)
		result.set_color("font_disabled_color", kind, Color("#92a0b7"))
		result.set_stylebox("normal", kind, _box(Color("#23324a"), OUTLINE))
		result.set_stylebox("hover", kind, _box(Color("#2a3a55"), accent))
		result.set_stylebox("pressed", kind, _box(Color("#354561"), accent))
		result.set_stylebox("disabled", kind, _box(SURFACE, OUTLINE))
		result.set_stylebox("focus", kind, focus)
	for kind: String in ["LineEdit", "TextEdit"]:
		result.set_color("font_color", kind, TEXT)
		result.set_color("font_placeholder_color", kind, MUTED)
		result.set_color("caret_color", kind, accent)
		result.set_stylebox("normal", kind, _box(INPUT, OUTLINE))
		result.set_stylebox("read_only", kind, _box(INPUT, OUTLINE))
		result.set_stylebox("focus", kind, focus)
	result.set_stylebox("panel", "PanelContainer", _box(SURFACE, OUTLINE, 15, 14))
	result.set_stylebox("panel", "PopupMenu", _box(SURFACE, OUTLINE, 5))
	result.set_stylebox("hover", "PopupMenu", _box(Color("#2a3a55"), accent))
	result.set_color("font_color", "PopupMenu", TEXT)
	result.set_constant("v_separation", "PopupMenu", 12)

	result.set_type_variation("PrimaryAction", "Button")
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		result.set_color(state, "PrimaryAction", INK)
	result.set_stylebox("normal", "PrimaryAction", _box(accent, accent))
	result.set_stylebox("hover", "PrimaryAction", _box(accent.lightened(0.15), accent))
	result.set_stylebox("pressed", "PrimaryAction", _box(accent.darkened(0.08), accent))
	result.set_type_variation("GameCard", "Button")
	result.set_stylebox("normal", "GameCard", _box(INK, OUTLINE, 0))
	result.set_stylebox("hover", "GameCard", _box(INK, accent.lightened(0.25), 0))
	var selected := _box(INK, accent, 0)
	selected.set_border_width_all(2)
	result.set_stylebox("pressed", "GameCard", selected)
	result.set_stylebox("focus", "GameCard", focus)
	result.set_type_variation("TopBar", "PanelContainer")
	result.set_stylebox("panel", "TopBar", _box(INK, OUTLINE, 4, 0))
	result.set_type_variation("FooterBar", "PanelContainer")
	var footer := _box(INK, OUTLINE, 3, 0)
	footer.set_content_margin(SIDE_LEFT, 10)
	footer.set_content_margin(SIDE_RIGHT, 10)
	result.set_stylebox("panel", "FooterBar", footer)
	_label(result, "FooterText", 11, MUTED)
	result.set_type_variation("FooterLink", "LinkButton")
	var footer_link_font := font.duplicate() as FontVariation
	footer_link_font.spacing_top = 0
	footer_link_font.spacing_bottom = 0
	var footer_link_focus := focus.duplicate() as StyleBoxFlat
	footer_link_focus.set_expand_margin_all(2)
	result.set_font("font", "FooterLink", footer_link_font)
	result.set_font_size("font_size", "FooterLink", 11)
	result.set_color("font_color", "FooterLink", MUTED)
	result.set_color("font_hover_color", "FooterLink", TEXT)
	result.set_color("font_focus_color", "FooterLink", TEXT)
	result.set_stylebox("focus", "FooterLink", footer_link_focus)
	result.set_type_variation("StatusPanel", "PanelContainer")
	result.set_stylebox("panel", "StatusPanel", _box(Color("#192941"), OUTLINE, 9))
	result.set_type_variation("FullResult", "PanelContainer")
	result.set_stylebox("panel", "FullResult", StyleBoxEmpty.new())
	result.set_type_variation("RecordLink", "Button")
	result.set_stylebox("normal", "RecordLink", StyleBoxEmpty.new())
	result.set_stylebox("hover", "RecordLink", _box(Color(accent, 0.09), accent, 0, 3))
	result.set_stylebox("pressed", "RecordLink", _box(Color(accent, 0.16), accent, 0, 3))
	result.set_type_variation("RecordLinkPanel", "PanelContainer")
	result.set_stylebox("panel", "RecordLinkPanel", _record_row(Color("#192a40"), OUTLINE))
	result.set_type_variation("RecordValuePanel", "PanelContainer")
	result.set_stylebox("panel", "RecordValuePanel", _record_row(Color("#101b2b"), OUTLINE))
	_label(result, "RecordField", 17, TEXT)
	_label(result, "RecordValue", 17, accent.lightened(0.2))
	_label(result, "RecordHint", 14, MUTED)
	_label(result, "RecordKey", 12, MUTED)
	_label(result, "RecordArrow", 22, accent)
	var plum := Color("#321f31")
	var brass := Color("#d2ad72")
	var character_bar := _box(plum, brass, 0, 0)
	character_bar.set_border_width_all(0)
	character_bar.border_width_bottom = 1
	character_bar.content_margin_left = 12
	character_bar.content_margin_right = 12
	result.set_type_variation("CharacterBar", "PanelContainer")
	result.set_stylebox("panel", "CharacterBar", character_bar)
	_label(result, "CharacterContext", 14, TEXT)
	_label(result, "CharacterSection", 12, brass.lightened(0.25))
	result.set_type_variation("EquipmentTile", "Button")
	result.set_stylebox("normal", "EquipmentTile", _box(Color("#211d29"), brass))
	result.set_stylebox("hover", "EquipmentTile", _box(plum, brass.lightened(0.25)))
	result.set_stylebox("pressed", "EquipmentTile", _box(plum.lightened(0.12), brass))
	result.set_stylebox("disabled", "EquipmentTile", _box(Color("#1b1c25"), OUTLINE))
	_label(result, "EquipmentGlyph", 24, brass)
	_label(result, "EquipmentSlot", 14, TEXT)
	_label(result, "BrandText", 23, TEXT)
	_label(result, "GameBarText", 14, accent.lightened(0.24))
	_label(result, "SectionTitle", 23, TEXT)
	_label(result, "FieldLabel", 14, MUTED)
	_label(result, "AccentText", 16, accent)
	_label(result, "StatusText", 15, TEXT)
	_label(result, "RequestText", 13, MUTED)
	_label(result, "SecondaryText", 14, MUTED)
	return result


static func _label(theme: Theme, style: String, size: int, color: Color) -> void:
	theme.set_type_variation(style, "Label")
	theme.set_font_size("font_size", style, size)
	theme.set_color("font_color", style, color)


static func _box(background: Color, edge: Color, padding: int = 10, radius: int = 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	return box

static func _record_row(background: Color, edge: Color) -> StyleBoxFlat:
	var style := _box(background, edge, 10, 3)
	style.set_border_width_all(0)
	style.border_width_bottom = 1
	return style
