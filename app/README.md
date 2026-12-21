# Blackclaw Census browser

A standalone Godot application and an extended example of the Blackclaw
GDScript SDK. Use it to discover public Daybreak Census collections, run
read-only queries, and inspect or copy the returned document. The app makes
requests directly to Daybreak. The service ID field is optional for brief
tests and stays in memory for the session.

## Run from source

Use Godot 4.7.2 stable and Python 3.10 or later. Run from the repository root:

```sh
python3 app/tools/prepare.py
godot --path app --editor
```

Press **F6** on the browser scene or **F5** to run the project. A terminal
launch after import is also available:

```sh
godot --headless --path app --editor --import
godot --path app
```

The preparation script stages the repository's generated GDScript package
and the Blackclaw logo in the ignored `app/addons/` directory. Run it after
updating the SDK. The app uses those sources directly.

## Explore a collection

1. Choose a known namespace or type another Census namespace. **Discover
   collections** populates the collection menu. You can also type a collection
   name directly.
2. Add optional filters as one `field=value` pair per line. Try
   `faction_id=1` in the default PlanetSide 2 faction collection. Use
   `c:show=faction_id,name` for a smaller reply. Repeated fields retain their
   input order. The page controls supply `c:start` and `c:limit`.
3. Run the query. Expand objects and arrays in the results tree or use **Copy
   JSON** to inspect the entire document elsewhere. The SDK presents large
   integer identifiers as strings when needed to preserve their exact digits.

A **Previous** or **Next** request repeats the last submitted namespace,
collection, and filters. **Run query** starts at the first page with the
current inputs. Upstream, HTTP, and transport failures appear without
displaying the service ID.

The enabled interface languages are English, Thai, and Arabic. English is the
fallback. Arabic uses right-to-left layout. The locale is stored in Godot's
local user data.

## Export and test

Install the Godot 4.7.2 export templates. The export script stages the
SDK, imports the project and places builds in `app/dist/` by default.

```sh
python3 app/tools/export.py web linux windows
python3 app/tools/export.py android
```

| Target | Run the output |
| --- | --- |
| Web | Serve the entire `app/dist/web/` directory over HTTP(S). The single-threaded Compatibility preset does not require cross-origin isolation. |
| Linux x86-64 | Launch `app/dist/linux/blackclaw.x86_64`. |
| Windows x86-64 | Launch `app/dist/windows/blackclaw.exe`. |
| Android | Configure the Java and Android SDK paths in Godot and install the debug APK at `app/dist/android/blackclaw.apk`. The preset includes ARM64 devices and x86-64 emulators. |
| macOS and iOS | Presets reserve the app's bundle identifier. Apple toolchain, signing, installation, and device verification remain pending. |

The Android command exports a debug-signed APK. Keep keystores in local tools
or the environment, outside the repository. Configure release signing
separately before publishing an Android build.

For the repeatable local verification workflow, start the test fixture
listener and use the debug builds:

```sh
python3 app/tools/export.py --debug web linux windows
python3 app/tools/smoke_server.py app/dist/web
```

Open the printed loopback URL with `?blackclaw-smoke=1` in Chrome. For Linux,
append `-- --blackclaw-smoke-url=http://127.0.0.1:PORT` to the executable
arguments, using the printed port. The Windows debug console wrapper accepts
the same arguments. The smoke workflow uses the same scene and controls as
the app, exercises collection discovery and a query, expands the returned
record, and prints `BLACKCLAW_SMOKE_PASS` after checking its exact identifier.
The loopback listener serves synthetic data and build files for verification.

For the same fixture on an Android emulator, add
`-- --blackclaw-smoke-url=http://127.0.0.1:PORT` to the Android preset’s
**Command Line > Extra Args** in a temporary project copy. Export a debug APK,
use `adb reverse tcp:PORT tcp:PORT`, then install and launch the APK. Read the
result marker from `adb logcat`. Keep those arguments out of the normal export.
The API 35 emulator validation uses the ANGLE graphics backend (`-gpu
swangle` with the tested emulator).

## Follow the implementation

- [Browser scene and controller](browser/) connects the controls to the SDK.
- [Query input](browser/query_input/) preserves ordered Census options.
- [Response tree](browser/response_tree/) lazily renders nested response fields.
- [GDScript SDK](../packages/gdscript/) owns HTTP, response decoding, and the OpenAPI routes.
- [Census query guide](https://github.com/mozrin/blackclaw/wiki/Query-guide) explains Census filters and pagination.
