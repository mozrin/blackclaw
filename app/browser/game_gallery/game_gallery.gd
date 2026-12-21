extends GridContainer
## Illustrated entry points into the four public Census products.

signal game_selected(index: int)

const ART := preload("game_worlds.png")
const EQ2_ART := preload("everquest-ii-daybreak.jpeg")
const PS2_ART := preload("planetside-2-daybreak.jpeg")
const GAMES := ["EverQuest II", "PlanetSide 2", "DC Universe Online", "Magic Online"]
const CARD_NAMES := ["EverQuest II", "PlanetSide 2", "DC Universe", "Magic Online"]
const LOOKUPS := ["GUIDE_CHARACTER", "GUIDE_ITEM", "GUIDE_CHARACTER", "GUIDE_TOURNAMENT"]
const ACCENTS := [Color("#f6c472"), Color("#91c8ff"), Color("#66d7ee"), Color("#ffb29e")]

var _buttons: Array[Button] = []


func _ready() -> void:
	for index: int in GAMES.size():
		var card := Button.new()
		card.name = "Game%d" % index
		card.custom_minimum_size.y = 86
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		card.theme_type_variation = "GameCard"
		card.tooltip_text = GAMES[index]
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
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(display)

	var art := TextureRect.new()
	art.texture = artwork(index)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scrim := TextureRect.new()
	scrim.texture = shade()
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var caption := VBoxContainer.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(caption)
	caption.anchor_left = 0
	caption.anchor_right = 1
	caption.anchor_top = 1
	caption.anchor_bottom = 1
	caption.offset_left = 10
	caption.offset_right = -10
	caption.offset_top = -64
	caption.offset_bottom = -7
	caption.add_theme_constant_override("separation", 1)
	_caption(caption, CARD_NAMES[index], 15, Color.WHITE)
	_caption(caption, LOOKUPS[index], 13, ACCENTS[index])


static func _caption(parent: Control, text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
