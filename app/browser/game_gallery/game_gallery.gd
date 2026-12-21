extends GridContainer
## Illustrated entry points into the four public Census products.

signal game_selected(index: int)

const ART := preload("game_worlds.png")
const EQ2_ART := preload("everquest-ii-daybreak.jpeg")
const PS2_ART := preload("planetside-2-daybreak.jpeg")
const GAMES := ["EverQuest II", "PlanetSide 2", "DC Universe Online", "Magic Online"]
const ART_FOCUS := [0.50, 0.50, 0.88, 0.83]
const LOOKUPS := ["GUIDE_CHARACTER", "GUIDE_ITEM", "GUIDE_CHARACTER", "GUIDE_TOURNAMENT"]
const ACCENTS := [Color("#f6c472"), Color("#91c8ff"), Color("#66d7ee"), Color("#ffb29e")]

var _buttons: Array[Button] = []


func _ready() -> void:
	for index: int in GAMES.size():
		var card := Button.new()
		card.name = "Game%d" % index
		card.custom_minimum_size.y = 48
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		card.size_flags_vertical = SIZE_EXPAND_FILL
		card.theme_type_variation = "GameCard"
		card.accessibility_name = GAMES[index]
		add_child(card)
		_buttons.append(card)
		_add_art(card, index)
		card.pressed.connect(func() -> void: game_selected.emit(index))


func select(index: int) -> void:
	for number: int in _buttons.size():
		_buttons[number].self_modulate = Color.WHITE if index < 0 or number == index else Color("#b2bad1")


func card_rect(index: int) -> Rect2:
	return _buttons[index].get_global_rect()


static func artwork(index: int) -> Texture2D:
	if index == 0:
		return EQ2_ART
	if index == 1:
		return PS2_ART
	var region := AtlasTexture.new()
	region.atlas = ART
	var tile := Vector2(floorf(ART.get_width() * 0.5), floorf(ART.get_height() * 0.5))
	region.region = Rect2(Vector2(index % 2, index >> 1) * tile, tile)
	region.filter_clip = true
	return region


static func shade(hero: bool = false) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	if hero:
		gradient.colors = PackedColorArray([Color("#090e1b"), Color(0.025, 0.04, 0.08, 0.22), Color(0.025, 0.04, 0.08, 0.43)])
	else:
		gradient.colors = PackedColorArray([Color(0.025, 0.04, 0.08, 0.12), Color(0.025, 0.04, 0.08, 0.21), Color("#090d19")])
	texture.gradient = gradient
	texture.fill_from = Vector2.ZERO
	texture.fill_to = Vector2(1.0, 0.0) if hero else Vector2(0.0, 1.0)
	return texture


func _add_art(card: Button, index: int) -> void:
	var display := Control.new()
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.offset_left = 2
	display.offset_top = 2
	display.offset_right = -2
	display.offset_bottom = -2
	display.clip_contents = true
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(display)

	var art := TextureRect.new()
	art.texture = artwork(index)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(art)

	var scrim := TextureRect.new()
	scrim.texture = shade()
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var inset := MarginContainer.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 12)

	var caption := VBoxContainer.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.alignment = BoxContainer.ALIGNMENT_END
	inset.add_child(caption)
	caption.add_theme_constant_override("separation", 2)
	var title := _caption(caption, GAMES[index], Color.WHITE)
	var guide := _caption(caption, LOOKUPS[index], ACCENTS[index])
	display.resized.connect(_fit_card.bind(display, art, title, guide, index))
	_fit_card(display, art, title, guide, index)


static func _fit_card(display: Control, art: TextureRect, title: Label, guide: Label, index: int) -> void:
	var image_size := art.texture.get_size()
	var art_scale := maxf(display.size.x / image_size.x, display.size.y / image_size.y)
	art.size = image_size * art_scale
	art.position = (display.size - art.size) * Vector2(ART_FOCUS[index], 0.50)
	title.add_theme_font_size_override("font_size", roundi(clampf(display.size.x * 0.09, 17, 30)))
	guide.add_theme_font_size_override("font_size", roundi(clampf(display.size.x * 0.065, 13, 18)))


static func _caption(parent: Control, text: String, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 2
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label
