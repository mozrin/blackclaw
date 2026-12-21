# Census contract and SDK generation

`census.yaml` describes the public read operations and Census response shapes.
The original generated operations keep their existing signatures. The
`Public Census` operations accept namespaces and collections at runtime and
return the upstream JSON envelope. The typed readers in `sdk/` use those
operations and preserve the full record tree.

Run from the repository root with Docker available:

```sh
python3 openapi/generate.py
python3 verification/run_examples.py
```

Generation validates the OpenAPI document with the pinned OpenAPI Generator
image, produces the client packages, applies format and serialization
corrections in `public_wire.py`, and installs the handwritten SDK layers from
`sdk/`. The C and .NET route constants come from OpenAPI Generator's normalized
JSON output. The GDScript addon also derives its routes from the normalized
contract and uses Godot's HTTP transport. The C++ interfaces use the generated
C routes through the native client. VB.NET references the same compiled
assembly and NuGet package as C#.

The fixture runner uses an HTTP server bound to loopback and disposable Linux
containers with host networking so the examples can reach it. It runs every
example by default. Pass language names such as `python csharp vbnet` to select
checks or use `--jobs` to set the number of parallel builds. Fixture data is
synthetic and includes integers larger than JavaScript's safe integer limit.
The [coverage inventory](COVERAGE.md) records representative live results and
the limits of that verification.

## PlanetSide 2 events

The `x-blackclaw-event-stream` section of the contract records the WebSocket
endpoint, environment names, and subscription fields. Use the event
subscription helper to prepare a WebSocket URL and subscription message.
Connect to that URL, send the message as a text frame once the connection is
open, and decode subsequent frames with the SDK. The returned object includes
status, subscription acknowledgments, or the original event payload.

TypeScript, Kotlin, Swift, and .NET also provide helpers that open a
WebSocket and send the subscription. In the other SDKs, use the application's
WebSocket transport with the supplied URL, message, and decoder. The native
C and C++ subscription APIs document ownership of these values.
Historical PlanetSide events remain accessible through the collection API.

## Add a language

1. Start with the existing collection operations in `census.yaml`. Reuse the
   open namespace, query and JSON response definitions.
2. For an OpenAPI Generator target, pin its configuration in
   `openapi/<target>.yaml` and register it in `generate.py`. For a target that
   needs a language-native transport, derive its route constants from the
   normalized specification. See `native_targets.py` for an implementation.
3. Keep persistent SDK code under `openapi/sdk/<target>/`. Use
   `public_wire.py` for small, checked corrections to generated output.
4. Add a runnable discovery, query and typed lookup example under
   `examples/<target>/`. Register its build command in
   `verification/run_examples.py` and verify that large identifiers and
   nested records survive decoding.
5. Regenerate, build the package and run the example against the common fixture
   server. Note supported platforms and native dependencies in the SDK README.
