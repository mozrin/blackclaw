extends Container
## Lays out gear on a shared four-column grid, with an optional two-column weapon tile.

const COLUMNS := 4
const GAP := 8.0
const ROW_HEIGHT := 86.0


func add_tile(tile: Button, joined_hands := false) -> void:
	tile.set_meta(&"columns", 2 if joined_hands else 1)
	add_child(tile)


func _get_minimum_size() -> Vector2:
	var cells := 0
	for tile: Control in get_children():
		cells += int(tile.get_meta(&"columns", 1))
	var rows := ceili(float(cells) / COLUMNS)
	return Vector2(0.0, rows * ROW_HEIGHT + maxi(0, rows - 1) * GAP)


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var cell := 0
	for tile: Control in get_children():
		var span: int = tile.get_meta(&"columns", 1)
		var column := cell % COLUMNS
		var row := floori(float(cell) / COLUMNS)
		var start := _column_edge(column)
		var end := _column_edge(column + span) - GAP
		var left := size.x - end if is_layout_rtl() else start
		fit_child_in_rect(tile, Rect2(left, row * (ROW_HEIGHT + GAP), end - start, ROW_HEIGHT))
		cell += span


func _column_edge(column: int) -> float:
	return floorf((size.x + GAP) * column / COLUMNS)
