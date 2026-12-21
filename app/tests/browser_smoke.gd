extends RefCounted
## Drives the exported project's actual controls against the shared Census fixture.


static func run(browser: Control) -> void:
	var tree := browser.get_tree()
	var run_query := browser.get_node("%Query") as Button
	var discover := browser.get_node("%Discover") as Button
	browser.get_node("%Namespace").text = "ps2:v2"
	discover.pressed.emit()
	if not await _wait_for_action(tree, discover):
		_finish(tree, "collection discovery timed out")
		return
	var discovered := browser.get_node("%Collections") as OptionButton
	if discovered.item_count != 3 or discovered.get_item_text(2) != "faction":
		_finish(tree, "collection discovery returned unexpected options")
		return

	browser.get_node("%Namespace").text = "eq2"
	browser.get_node("%Collection").text = "character"
	browser.get_node("%Filters").text = "id=9007199254740993"
	run_query.pressed.emit()
	if not await _wait_for_action(tree, run_query):
		_finish(tree, "query timed out")
		return
	var result_tree := browser.get_node("%Results") as Tree
	var response := result_tree.get_root()
	if response == null or response.get_first_child() == null:
		_finish(tree, "query response tree is empty")
		return
	var row := response.get_first_child()
	if row.get_text(0) != "character_list":
		_finish(tree, "query response has an unexpected root")
		return
	row.collapsed = false
	var record := row.get_first_child()
	record.collapsed = false
	var identifier := record.get_first_child()
	if identifier.get_text(1) != '"9007199254740993"':
		_finish(tree, "identifier did not survive the result display")
		return
	_finish(tree, "")


static func _wait_for_action(tree: SceneTree, button: Button) -> bool:
	var end := Time.get_ticks_msec() + 18000
	while button.disabled and Time.get_ticks_msec() < end:
		await tree.process_frame
	return not button.disabled


static func _finish(tree: SceneTree, error: String) -> void:
	if error.is_empty():
		print("BLACKCLAW_SMOKE_PASS")
	else:
		push_error("BLACKCLAW_SMOKE_FAIL: " + error)
	if not OS.has_feature("web") and not OS.has_feature("android"):
		tree.quit(0 if error.is_empty() else 1)
