# Census browser verification

The app uses Godot 4.7.2 stable. The commands in the
[app guide](README.md#export-and-verify) reproduce the fixture runs. The
[SDK coverage inventory](../openapi/COVERAGE.md) tracks product namespaces,
public surfaces and upstream restrictions.

| Area | Evidence |
| --- | --- |
| Startup | The Linux export passed checks for viewport coverage, all 34 scenes, their credits and crop dimensions, and two complete shuffle cycles. Chromium on the existing HTTPS preview checked edge-to-edge artwork with overlaid controls at 390 × 692, 390 × 844, and 1440 × 900, matching credits, a different first slide across launches, and handoff to the Census browser. Previous Android coverage verified the system launch icon and the first two scenes. |
| Service ID setup | Chromium verified the startup gate, Daybreak registration in a separate tab, and cookie persistence across reloads. Mobile browser checks verify that tapping the service ID focuses the native text input with automatic capitalization disabled and normalizes typed or pasted IDs to lowercase. Consenting without an ID made an anonymous live PlanetSide 2 discovery request and item lookup. Native fixtures also exercised remembering a personal ID, clearing it, and redacting it from request details. |
| Guided lookups | Shared fixtures exercise EverQuest II and DC Universe Online characters, a PlanetSide 2 item, and a Magic Online tournament through the actual app controls and public SDK. |
| Discovery | Shared fixtures open the Characters family, choose its base collection, drill into a deeper subgroup and reveal custom source and collection inputs only on demand. The Web preview queried the live EverQuest II inventory and showed inline help for the exact name `character`. |
| Collection queries | Fixtures cover a runtime namespace and collection, repeated and escaped filters, projection, sorting, joins, resolves, pagination, counts and an empty page. Search details preserve the effective URL with the service ID redacted. |
| Results | Fixtures verify unknown fields, arrays, null versus omission, joined data and identifiers above JavaScript's safe integer range. Chromium read the full live EverQuest II record back from the clipboard. |
| Equipment | The Godot fixture opens equipped and appearance grids, loads an item by its numeric ID, preserves a wide ID when the item is unavailable, and restores focus when returning. The pinned equipment bar is checked in English and Arabic. |
| Other surfaces | Fixtures cover XML, a public image, and a scoped PlanetSide WebSocket subscription, including its decoded event payload. Errors distinguish transport failures, HTTP failures, unsupported counts and Census errors returned with HTTP 200. |
| Locales and credits | The 23 enabled catalogs contain the same 247 app-owned UI keys and format tokens. The Godot smoke suite verifies the language menu, localized credits, Arabic direction, and the same English advancement name with English and Thai field labels. Klingon, Vulcan, and Elvish (Quenya) remain experimental language drafts. |
| Fixed homepage | Shared fixtures verify four equally sized game cards fill the available grid and the custom Census source stays within the fixed homepage. Chromium covers 320 and 390 px portrait phones, 844×390 landscape, 820 px tablets, and 1440 px desktops. The public preview also passed Arabic layout, a stationary drag, tap navigation after rotation and access to the custom Census source. |
| Layout and navigation | Chromium screenshots from the same HTTPS preview show the game chooser at phone, tablet and desktop sizes, the 390 px game and credits views, and the Arabic game bar. Live browser checks at the preview covered an EverQuest II lookup and scrolling while both bars stayed in place. The fixture suite covers separate PlanetSide namespaces, a custom namespace, Back and Home, and the fixed half-height game bar. |
| Pointer input | Chromium emulated touch and a real mouse pointer on the HTTPS preview. A hold and a hold followed by a drag did not activate either the example button or a text field. A short click ran exactly one live lookup. Simulated keyboard occlusion kept the focused record ID above the footer, and Enter submitted the typed ID. |
| Web | Release export loaded through the temporary Cloudflare URL. The 24-language debug fixtures passed at 320×640 and 1180×780. |
| Android | The regular APK exported with the production application ID. A separately named QA APK ran the 24-language shared fixtures on an API 35 x86-64 emulator with ANGLE. Focus and rotation were observed. The soft keyboard did not appear in the emulator with either the prior or current Godot app, so physical Android keyboard behavior remains unverified. |
| Linux | The exported x86-64 executable passed the 24-language fixtures in headless mode. Previous graphical checks used Xvfb and Mesa. |
| Windows | The exported x86-64 executable passed the 24-language fixtures in Wine and Mesa. Native Windows and Apple hardware checks remain outstanding. Apple export presets are present in the project. |

## Live Census checks

The public HTTPS preview loaded the full EverQuest II record
`450971707027`, displayed its level and browsed its collection family.
The PlanetSide 2 item lookup loaded item `80`. Separate direct probes used
the public service ID to check DC Universe Online and Magic Online lookups
and representative XML responses. The exact PlanetSide event payload and
each error case are fixture evidence. The app's language setting preserves
the wire names and retains the full record by default.
