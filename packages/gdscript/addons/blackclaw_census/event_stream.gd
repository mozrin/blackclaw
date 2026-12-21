extends Node
## Connects to a scoped public PlanetSide 2 event subscription.

signal state_changed(state: String)
signal frame_received(document: Dictionary)
signal failed(kind: String, code: int)

const Subscription := preload("event_subscription.gd")
const CONNECT_TIMEOUT := 15.0
const PACKETS_PER_FRAME := 24
const ENVIRONMENTS := ["ps2", "ps2ps4us", "ps2ps4eu"]

var _socket: WebSocketPeer
var _subscription_message := ""
var _connect_elapsed := 0.0
var _sent := false
var _closing := false


func _ready() -> void:
	set_process(false)


func _exit_tree() -> void:
	if _socket != null:
		_socket.close()


## Opens one subscription. An optional endpoint can be supplied by a fixture.
func open_subscription(service_id: String, environment: String,
		characters: Array[String], worlds: Array[String], events: Array[String] = ["all"],
		match_both: bool = false, endpoint_override: String = "") -> Dictionary:
	if not is_inside_tree() or _socket != null or environment not in ENVIRONMENTS or events.is_empty():
		return {"ok": false, "kind": "request"}
	var subscription := Subscription.prepare(service_id, characters, worlds, environment, events, match_both)
	if not subscription.ok:
		return subscription
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1024 * 1024
	var endpoint: String = subscription.url if endpoint_override.is_empty() else endpoint_override
	var error := _socket.connect_to_url(endpoint)
	if error != OK:
		_socket = null
		return {"ok": false, "kind": "transport", "code": error}
	_subscription_message = subscription.message
	_connect_elapsed = 0.0
	_sent = false
	_closing = false
	set_process(true)
	state_changed.emit("connecting")
	return {"ok": true}


func stop() -> void:
	if _socket == null:
		return
	_closing = true
	_socket.close()
	state_changed.emit("closing")


func _process(delta: float) -> void:
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			_connect_elapsed += delta
			if _connect_elapsed >= CONNECT_TIMEOUT:
				_finish("transport", ERR_TIMEOUT)
		WebSocketPeer.STATE_OPEN:
			_receive()
		WebSocketPeer.STATE_CLOSED:
			var code := _socket.get_close_code()
			_finish("" if _closing or code == 1000 else "transport", code)


func _receive() -> void:
	if not _sent:
		var error := _socket.send_text(_subscription_message)
		if error != OK:
			_finish("transport", error)
			return
		_sent = true
		state_changed.emit("connected")
	for index: int in mini(_socket.get_available_packet_count(), PACKETS_PER_FRAME):
		if _closing:
			return
		var decoded := Subscription.decode(_socket.get_packet().get_string_from_utf8())
		if decoded.ok:
			frame_received.emit(decoded.data)
		else:
			failed.emit("invalid_document", ERR_PARSE_ERROR)


func _finish(kind: String, code: int) -> void:
	_socket = null
	_subscription_message = ""
	set_process(false)
	state_changed.emit("closed")
	if not kind.is_empty():
		failed.emit(kind, code)
