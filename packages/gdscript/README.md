# Blackclaw for GDScript

This Godot 4 addon provides read-only Census collection discovery, queries,
counts, XML and image retrieval, and typed character and tournament lookups.
The client uses Godot's asynchronous `HTTPRequest` node. Copy
`addons/blackclaw_census/` into your Godot project's `addons/` folder, create
a client node with a service ID, and add it to your scene tree before making
requests.

```gdscript
const CensusClient := preload("res://addons/blackclaw_census/census_client.gd")

func _ready() -> void:
	var census := CensusClient.new("example")
	add_child(census)
	var result: Dictionary = await census.character(CensusClient.EQ2, "450971707027")
	if result.ok and result.data != null:
		print(result.data.name, " ", result.data.level)
```

Requests return a dictionary with an `ok` flag and either `data` or failure
details. Once a request has been built, `request_url` gives its encoded address
with the service ID redacted. XML calls return the original body and classify
Census error roots even when HTTP succeeds. XML collection pages expose their
`returned` count when Census supplies it. Pass advertised image paths to
`image_at()` to retrieve a public asset. The `unsupported` result means a
collection reports a negative count. An empty typed lookup returns `null` data.
Typed lookup methods accept optional ordered Census query pairs. Ordered query pairs allow
repeated Census filters. The `raw` dictionary retains the complete JSON
record, with large JSON integer tokens decoded as strings to preserve exact
identifiers. Use `event_stream.gd` for a scoped PlanetSide 2 event subscription. The node
owns its socket and emits `state_changed`, `frame_received`, and `failed`
signals. Add it to the scene, connect the signals, and call
`open_subscription(service_id, environment, characters, worlds, events)`. Pass
at least one character or world ID, and call `stop()` when leaving the view.
Choose `ps2`, `ps2ps4us`, or `ps2ps4eu` for the environment. The original
`event_subscription.gd` descriptor and decoder also support caller-owned sockets.

[Runnable Godot example](../../examples/gdscript/) · [OpenAPI contract](../../openapi/census.yaml)

Pass an empty service ID, such as `CensusClient.new("")`, to leave the
service ID segment out of REST requests. Daybreak may throttle these
requests. PlanetSide event subscriptions use a personal service ID.
