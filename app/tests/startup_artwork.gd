extends SceneTree
## Checks the startup deck, credits, and both crops for each slide.

const Startup := preload("res://startup/startup.gd")
const StartupScene := preload("res://startup/startup.tscn")


func _initialize() -> void:
	var result := _verify_fullscreen_scene()
	if result.is_empty():
		result = _verify_artwork()
	if result.is_empty():
		print("BLACKCLAW_STARTUP_ARTWORK_PASS")
	else:
		push_error(result)
	quit(0 if result.is_empty() else 1)


func _verify_fullscreen_scene() -> String:
	var scene := StartupScene.instantiate()
	var frame := scene.get_node("Frame") as Control
	var current := frame.get_node("Artwork") as TextureRect
	var incoming := frame.get_node("Incoming") as TextureRect
	var covers_viewport := (
		frame.anchor_right == 1.0 and frame.anchor_bottom == 1.0
		and current.anchor_right == 1.0 and current.anchor_bottom == 1.0
		and incoming.anchor_right == 1.0 and incoming.anchor_bottom == 1.0
		and current.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED
		and incoming.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED
	)
	scene.free()
	return "" if covers_viewport else "Both startup images must cover the viewport."


func _verify_artwork() -> String:
	var startup := Startup.new()
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(Startup.LANDSCAPE_MANIFEST))
	if not manifest is Dictionary or manifest.size() < 24:
		startup.free()
		return "Expected at least two dozen startup slides."
	startup._landscapes = manifest
	var result := _verify_deck(startup)
	startup.free()
	return result


func _verify_deck(startup: Startup) -> String:
	var count := startup._landscapes.size()
	for cycle in 2:
		var seen: Dictionary = {}
		for index in count:
			var filename := startup._next_landscape()
			if seen.has(filename) or filename == startup._current_landscape:
				return "The slideshow repeated %s in cycle %d." % [filename, cycle + 1]
			startup._current_landscape = filename
			seen[filename] = true
			if cycle == 0:
				var details: Dictionary = startup._landscapes[filename]
				if details.credit.is_empty() or details.source.is_empty():
					return "Missing attribution for " + filename
				startup._portrait = true
				var portrait := startup._load_artwork(filename)
				startup._portrait = false
				var wide := startup._load_artwork(filename)
				if portrait == null or wide == null:
					return "Missing crop for " + filename
				if portrait.get_size() != Vector2(540, 1170) or wide.get_size() != Vector2(1170, 540):
					return "Unexpected crop dimensions for " + filename
	return ""
