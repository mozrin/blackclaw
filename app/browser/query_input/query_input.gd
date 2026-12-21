extends RefCounted
## Converts one filter per line to ordered Census pairs and keeps repeated keys.


static func parse(text: String) -> Dictionary:
	var pairs: Array = []
	var line_number := 0
	for raw_line: String in text.split("\n"):
		line_number += 1
		var line := raw_line.strip_edges()
		if line.is_empty():
			continue
		var separator := line.find("=")
		if separator <= 0:
			return {"ok": false, "line": line_number}
		var name := line.left(separator).strip_edges()
		if name.is_empty() or name in ["c:start", "c:limit"]:
			return {"ok": false, "line": line_number}
		pairs.append([name, line.substr(separator + 1).strip_edges()])
	return {"ok": true, "pairs": pairs}
