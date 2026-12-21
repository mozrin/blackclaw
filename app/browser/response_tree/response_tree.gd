extends Tree
## Presents Census response trees and creates descendants when a branch opens.

const VALUE_PREVIEW := 180


func _ready() -> void:
	item_collapsed.connect(_on_item_collapsed)
	set_column_expand_ratio(0, 2)
	set_column_expand_ratio(1, 3)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		var root := get_root()
		if root != null:
			_update_group_labels(root)


func show_document(document: Dictionary) -> void:
	clear()
	var root := create_item()
	hide_root = true
	_append_children(root, document)


func _append_children(parent: TreeItem, value: Variant) -> void:
	if value is Dictionary:
		for key: String in value:
			_add_field(parent, key, value[key])
	elif value is Array:
		for index: int in value.size():
			_add_field(parent, "[%d]" % index, value[index])


func _add_field(parent: TreeItem, key: String, value: Variant) -> void:
	var item := create_item(parent)
	item.set_text(0, key)
	if value is Dictionary or value is Array:
		var group: Array = ["OBJECT" if value is Dictionary else "ARRAY", value.size()]
		item.set_metadata(1, group)
		item.set_text(1, "%s %d" % [tr(group[0]), group[1]])
		if not value.is_empty():
			item.set_metadata(0, value)
			create_item(item)
			item.collapsed = true
		return
	var text := JSON.stringify(value)
	item.set_text(1, text.left(VALUE_PREVIEW))
	item.set_tooltip_text(1, text)


func _on_item_collapsed(item: TreeItem) -> void:
	if item.collapsed:
		return
	var value: Variant = item.get_metadata(0)
	if value == null:
		return
	item.set_metadata(0, null)
	var placeholder := item.get_first_child()
	if placeholder != null:
		placeholder.free()
	_append_children(item, value)


func _update_group_labels(item: TreeItem) -> void:
	var group: Variant = item.get_metadata(1)
	if group is Array:
		item.set_text(1, "%s %d" % [tr(group[0]), group[1]])
	for child: TreeItem in item.get_children():
		_update_group_labels(child)
