# Blackclaw Census browser

Explore public Daybreak Census data from a phone, tablet, or desktop. Pick a
game to find an EverQuest II character, a PlanetSide 2 item, a DC Universe
Online character, or a Magic Online tournament. The browser is a read-only
reference app for the public [GDScript SDK](../packages/gdscript/).

[Phone layout](screenshots/phone.jpeg) · [Landscape layout](screenshots/phone-landscape.jpeg) ·
[Tablet layout](screenshots/tablet.jpeg) ·
[Desktop layout](screenshots/desktop.jpeg) · [Phone results](screenshots/phone-record.jpeg) ·
[Collection help](screenshots/phone-collection.jpeg) ·
[EverQuest II game bar](screenshots/phone-game.jpeg) ·
[Arabic homepage](screenshots/phone-arabic.jpeg) · [Arabic game bar](screenshots/phone-game-arabic.jpeg) ·
[Language picker](screenshots/phone-language-picker.jpeg) ·
[Credits](screenshots/phone-credits.jpeg) ·
[Startup artwork](screenshots/phone-startup.jpeg)

## Run from source

Install Godot 4.7.2 stable and Python 3.10 or newer. From the repository root:

```sh
python3 app/tools/prepare.py
godot --path app --editor
```

Press **F5** to run the project. Preparation stages the generated SDK and logo
in the ignored `app/addons/` directory. Run it again after any SDK changes.

## Start the app

Blackclaw shows themed artwork while the app starts. Each scene holds for at
least three seconds. A fast start shows two scenes. A slower start continues
through the four-game sequence. The logo and progress indicator sit below
the artwork. Browsers that request reduced motion see direct cuts between
scenes. [Magic Online loading artwork](screenshots/phone-startup-magic.jpeg)

## Set up a Census service ID

Each time you launch without a saved ID, enter your own ID or confirm
**OK, continue without an ID**. Daybreak may throttle or block requests
without an ID. **Get a service ID in a new tab** opens Daybreak's registration form. Then
return to Blackclaw and enter the ID with or without the `s:` prefix. The field
shows the ID and converts it to lowercase as you type or paste.
[Daybreak's service ID registration](https://census.daybreakgames.com/#devSignup)

Choose **Remember on this device** to save it in a first-party cookie on
Web or in the app's local settings on native builds. Leave that option off to
use the ID for this session. Change the ID under **Advanced options** →
**Service ID**. Continuing without an ID also removes a previously saved ID.
PlanetSide live events require a personal service ID.

## Find and inspect data

The four games fill Home between the header and footer. All four cards and
**Other Census data source** are visible without scrolling. Wide landscape
screens show the four cards in one row.

1. Select a game from Home. The game artwork folds into a slim, sticky bar under
   the Blackclaw title. PlanetSide 2 shows separate PC, US PlayStation and EU
   PlayStation choices. Choose **Other Census data source** to enter an exact
   public namespace. Enter a record ID or use **Try an example record**. The
   **Collection** picker loads the available names
   from Census. Related collections sit under expandable families. Choose
   **Other** there to enter an exact collection name.
2. Use **What to retrieve** for collection queries, ID lookups, counts,
   XML, images, or PlanetSide events. **Advanced options** opens a full page
   for filters, page size, fields to show, sorting, joins, resolves, and a
   service ID. Leave **Fields to show** blank for the complete upstream record.
3. Tap a row with an arrow to open its details. The title bar's Back arrow
   returns one step and Home takes you to the game chooser. Results use
   plain-language labels for known fields and identify unfamiliar fields by
   their Census names. **Copy** copies the complete JSON or XML response.
   **Search details** shows the effective request with its service ID redacted.
   Nested objects and collections open as long as they contain data. Empty
   boxes can be selected and stay on the current page. Collection headings
   show their exact Census key in a caption. Open an object to see its key
   among the data fields. Game names and copied Census data retain their
   source values.
   A single EverQuest II character opens a profile with links to the Census
   data available for that character. **Equipment** opens a four-column grid
   with Primary and Secondary side by side. A two-handed weapon spans both slots.
   Finger, wrist, and ear slots show the character’s left or right side.
   The left drawer opens character sections. The right drawer shows character stats.
   Switch between **Equipped** and **Appearance**, then tap an occupied slot
   for the item’s details. On desktop, hover over a slot to see the item name.
   Back returns to the same slot. The **Equipment** label stays next to the
   character name as the grid scrolls. Open **Raw data** for the full record.
   In an EverQuest II character’s **Player-versus-player combat** section,
   **Last killer** opens the linked character when Census returns a record.
   An empty or unavailable reference stays on the PvP page with its status.
4. **Show record image** loads an advertised public image. For a stand-alone
   image, choose **View a public Census image** and enter a path such as
   `/files/ps2/images/static/5391.png`. For PlanetSide events, enter a
   character or world ID and event names. **Stop stream** closes the subscription.

Tap the globe to open the language picker. It offers 23 interface languages,
including Klingon, Vulcan, and Elvish (Quenya). Choosing a language returns
you to the screen you were on. Arabic uses right-to-left layout. The collection picker translates common
labels, and its info buttons explain them and show the exact Census name.
A translated label still searches the same collection. Census sometimes
supplies translations of record values. The documented `c:lang` option can
filter those existing translations through Advanced options. Raw results retain
the exact Census field names, values and identifiers.
[Daybreak Census query controls](https://census.daybreakgames.com/#commands)

The app keeps query inputs and
results during resizing and rotation.

Drag from a field or button to scroll with a finger or mouse. Only a quick
tap or click activates a control on release. Holding or dragging leaves the
control inactive. The title bar, selected game bar, and version footer stay
visible as you scroll.

Tap **© 2026 Mozrin** in the footer to open the credits page. It lists sources
for the Census, game artwork, constructed languages, Godot, and the bundled
fonts. It follows the selected UI language. The Back arrow restores the
previous screen.

Blackclaw is an independent community app. See the
[artwork credits](browser/game_gallery/README.md) and
[verified Census coverage](../openapi/COVERAGE.md) for source and permission
details, supported surfaces, and upstream limits.

## Export and verify

Install the Godot 4.7.2 export templates. For Android, configure the Java and
Android SDK paths in Godot. From the repository root:

```sh
python3 app/tools/export.py web linux windows android
```

| Target | Output |
| --- | --- |
| Web | Serve `app/dist/web/` over HTTP(S). Its single-threaded Compatibility preset works without cross-origin isolation. |
| Linux | Run `app/dist/linux/blackclaw.x86_64`. |
| Windows | Run `app/dist/windows/blackclaw.exe`. |
| Android | Install the debug-signed `app/dist/android/blackclaw.apk`. The preset includes ARM64 devices and x86-64 emulators. |
| macOS and iOS | Presets are present. Apple signing, installation, and hardware checks require Apple tooling. |

Keep signing keys in the local environment. Android release distribution
requires its separately configured signing setup.

Run the fixture suite with a local HTTP server. The optional WebSocket
server uses Python's `websockets` package and tests the SDK-owned connection,
subscription acknowledgement, event decoding, and shutdown.

```sh
python3 verification/fixture_server.py --port 18746
python -m pip install websockets==16.0  # Use a Python virtual environment.
python3 verification/event_fixture.py --port 18745
```

In another terminal:

```sh
godot --headless --path app --editor --import
godot --headless --path app -- \
  --blackclaw-smoke-url=http://127.0.0.1:18746 \
  --blackclaw-stream-url=ws://127.0.0.1:18745
```

The same arguments work on debug desktop exports. The success marker is
`BLACKCLAW_SMOKE_PASS`. For Web, export in debug mode and use
`app/tools/smoke_server.py app/dist/web` as the local origin. Open the printed
URL with `?blackclaw-smoke=1` to run the HTTP fixtures in the browser.
The WebSocket fixture is optional and is verified separately in native runs.

For Android emulator checks, add the smoke arguments to the Android preset's
**Command Line > Extra Args** in a temporary project copy. Use
`adb reverse tcp:18746 tcp:18746` and, for the event test,
`adb reverse tcp:18745 tcp:18745`. Export the test APK and read the result with
`adb logcat`. The regular export uses the public endpoints.

See the [fixture and platform verification record](VERIFICATION.md).

## Follow the implementation

- [Browser scene and controller](browser/) coordinate navigation, operations,
  and the result state.
- [Game gallery](browser/game_gallery/) owns the art and theme selection.
- [Safe area](browser/browser_safe_area/) keeps the focused field in view on phones.
- [Query input](browser/query_input/) preserves ordered Census arguments and
  repeated keys. [Response tree](browser/response_tree/) creates nested rows as
  the user opens them.
- [The GDScript SDK](../packages/gdscript/) owns URLs, request serialization,
  HTTP and WebSocket transport, decoding, and results. See the
  [shared contract](../openapi/census.yaml) for the wire behavior.
