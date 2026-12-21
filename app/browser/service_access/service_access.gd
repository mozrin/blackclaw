extends RefCounted
## Keeps the player's optional service ID on this device.

const SIGNUP_URL := "https://census.daybreakgames.com/#devSignup"
const COOKIE_NAME := "blackclaw_census_service_id"
const NATIVE_PATH := "user://census_access.cfg"


static func personal_id(input: String) -> String:
	var value := input.strip_edges().to_lower().trim_prefix("s:")
	if value.is_empty() or value == "example":
		return ""
	for character: String in value:
		if not "abcdefghijklmnopqrstuvwxyz0123456789".contains(character):
			return ""
	return value


static func remembered_id() -> String:
	if OS.has_feature("web"):
		var document := JavaScriptBridge.get_interface("document")
		var prefix := COOKIE_NAME + "="
		for cookie: String in String(document.cookie).split(";"):
			var pair := cookie.strip_edges()
			if pair.begins_with(prefix):
				return personal_id(pair.trim_prefix(prefix))
		return ""
	var config := ConfigFile.new()
	config.load(NATIVE_PATH)
	return personal_id(String(config.get_value("census", "service_id", "")))


static func remember(value: String) -> bool:
	if value.is_empty() and remembered_id().is_empty():
		return true
	if OS.has_feature("web"):
		var document := JavaScriptBridge.get_interface("document")
		var location := JavaScriptBridge.get_interface("location")
		var path := String(location.pathname).get_base_dir().trim_suffix("/") + "/"
		var attributes := "; Path=%s; SameSite=Strict" % path.replace(";", "%3B")
		if String(location.protocol) == "https:":
			attributes += "; Secure"
		elif String(location.hostname) not in ["localhost", "127.0.0.1", "[::1]"]:
			return false
		var age := 0 if value.is_empty() else 31536000
		document.cookie = "%s=%s; Max-Age=%d%s" % [COOKIE_NAME, value, age, attributes]
		return remembered_id() == value

	var config := ConfigFile.new()
	if not value.is_empty():
		config.set_value("census", "service_id", value)
	return config.save(NATIVE_PATH) == OK


static func configure_web_keyboard(editing_service: bool) -> void:
	if not OS.has_feature("web"):
		return
	var document := JavaScriptBridge.get_interface("document")
	var canvas: JavaScriptObject = document.querySelector("canvas")
	var input: JavaScriptObject = canvas.parentElement.querySelector("input")
	if input == null:
		return
	if editing_service:
		input.setAttribute("autocapitalize", "none")
		input.setAttribute("autocorrect", "off")
		input.setAttribute("spellcheck", "false")
	else:
		for attribute: String in ["autocapitalize", "autocorrect", "spellcheck"]:
			input.removeAttribute(attribute)


static func open_signup() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").open(SIGNUP_URL, "_blank", "noopener,noreferrer")
	else:
		OS.shell_open(SIGNUP_URL)
