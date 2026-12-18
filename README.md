# Player ESP, camera aim and Loot ESP in one client file

`client_visuals_aim.lua` contains all runtime GUI, camera, Chams, Player ESP, Loot ESP, input, and session-profile code in one file. It has no module, downloaded UI library, or Studio-project dependency. It needs an existing Roblox client Luau execution context exposing standard engine services and datatypes. The checks and preview utilities are optional development tools, not runtime dependencies.

"Universal" here means standard Player/Character/Humanoid targeting and a documented standard-Tool fallback for item display, with no game-specific paths or weapon hooks. It does not establish compatibility with every game's loot, character, price, or shooting system. No live loading interface or actual Rob Rush runtime was supplied.

## Menu

The original screenshot (`codex-clipboard-9385eda0-1715-408e-beec-3faa10a878f0.png`) defines the outer menu. Its base 650-by-496 frame, 146-pixel sidebar, header, colors, border, placement rules, and scale behavior are preserved. The new screenshot (`codex-clipboard-b5afcefd-60d9-4839-b538-531ffcac03ed.png`) supplies the Aimbot/FOV/Gun Mods grouping inside the Aim page, which is now initially selected. The existing frame was not resized to accommodate these groups.

The Loot ESP grouping follows `codex-clipboard-10a16abe-7676-4b3d-9b6c-e305161a4426.png` and occupies the lower left of Visuals. The surrounding frame remains unchanged.

The Players grouping follows `codex-clipboard-5577fc3b-6419-4b26-ae8d-c2d19a6e9ce2.png`. Its controls occupy the left of Players; shared camera and distance controls remain on the right. The original 650-by-496 frame and 146-pixel sidebar remain unchanged.

Misc > Menu follows `codex-clipboard-9a3e9859-66f6-4d10-9c54-f52ffdc24ae5.png`: Right Shift, optional interface panels, font choice, 95% scale and Unload. The base frame dimensions remain the same; its requested display scale is now 95%.

Configs follows `codex-clipboard-8bf6221e-f0ce-40ac-8b64-0ba3deab2301.png`: a large selection list, Config name input, Create/Delete row and Load/Save row. Reset defaults remains available on the right. The original outer frame is unchanged.

| Page | Connected controls |
| --- | --- |
| Aim | Aimbot and key capture, mobile lock, smoothness, sticky target, FOV radius/color, Tracer/color; explicitly unavailable ADS/Gun Mods controls |
| Visuals | Chams, FOV circle, watermark, keybind panel, Chams appearance and Loot ESP with color, optional bind, distance and minimum value |
| Players | Player ESP enable/bind, full/corner boxes, fill, username, health, distance, equipped Tool, inventory-worth display and five color pickers; shared Chams/team/camera controls |
| Misc | Menu key, watermark, complete binding list, screen toggle button, font, percent scale, key instructions and Unload |
| Configs | Named session-config list, name input, Create/Delete/Load/Save, restore defaults and status |

Save/load includes both feature and interface settings. Configs last only until the script stops. Delete, Load and Save are disabled without a selected config. The shared controls stay synchronized across pages. UI selection owned by this menu is restored when the menu hides or stops.

The saved profile includes the binding, smoothness, sticky/mobile options, and independent colors. Loading a profile releases live hold/mobile-lock state; it does not resume a previously held input.

Loot enabled/color/binding/distance/threshold settings are also included. World-object references and source data are not stored in profiles.

Player overlay component flags, colors, fill transparency and its optional key are included. Inventory valuation data is independent of profiles and is never fabricated or persisted as configuration.

The reference title and labels were adapted to the available features. Sidebar icons use drawn GUI primitives. Inter is now the selected runtime font; the earlier reference's exact font is unknown. The five `*-preview.png` files are **synthetic layout illustrations** generated from the source-created GUI tree with Windows GDI+ and Segoe UI. They approximate layout rather than actual Inter/Gotham glyph metrics and are not Roblox screenshots.

## Named configs

| Control | Behavior |
| --- | --- |
| Config List | Sorted by name using ASCII case folding. Click a row to select; selection does not apply its settings. The selected row is highlighted. The list scrolls vertically when needed. |
| Config name | Input for creating a new config. Leading/trailing whitespace is trimmed. Names must contain 1-40 valid UTF-8 code points without embedded control characters; raw input is bounded to 160 bytes. ASCII case-insensitive duplicates are rejected. Unicode case variants remain distinct. Names are literal text, never file paths or markup. |
| Create | Captures current feature/interface settings, selects the new config and clears the input. Enter in the visible input also creates. Up to 32 configs are retained. |
| Delete | Removes only the selected config. Selection moves to the next surviving row or the preceding final row. Current applied settings remain unchanged. After the last deletion, selection-dependent controls are disabled. |
| Load | Applies the selected snapshot, refreshes the UI and releases transient hold/mobile-lock state. |
| Save | Replaces the selected config's snapshot with current settings. It does not create or rename a config. |
| Reset defaults | Applies the original defaults without deleting or overwriting saved configs. |

The input is used only by Create. Empty, malformed, duplicate or over-capacity submissions report a status and preserve existing snapshots. List mutations return its scroll position to the top. Row objects and their event handlers are reused within the 32-row bound.

Storage is **session-only**: Unload, Stop, rerunning the script, leaving or restarting clears all configs. No disk API, backend, DataStore, export/import or cross-session persistence is connected. The preview's two numeric names are synthetic examples copied from the reference; the actual list starts empty. Configs do not store live object references, inventory valuations, key-held state, menu drag position or the configs themselves.

The list and input use documented [ScrollingFrame](https://create.roblox.com/docs/reference/engine/classes/ScrollingFrame) and [TextBox](https://create.roblox.com/docs/reference/engine/classes/TextBox) properties/events. Runtime code remains in `client_visuals_aim.lua`, with no new dependency.

## Controls

| Control | Action |
| --- | --- |
| C | Toggle player Chams; initially enabled |
| F | Toggle camera Aim; initially disabled |
| Hold right mouse button | Default Aim activation; first enable Aimbot in the menu or press F |
| Click MB2 binding label, then press a key/button | Rebind to an unreserved keyboard key or MB1/MB2; Escape cancels capture |
| Mobile LOCK button | Toggle manual target lock when Aimbot is enabled; shown only when its option and TouchEnabled are both true |
| Visuals > Loot ESP > Enabled | Toggle item highlights; initially disabled |
| Click Loot's None/binding label | Capture an optional toggle key; Backspace clears it to None; Escape cancels |
| Players > Enabled | Toggle the 2D player overlay; initially disabled |
| Click Players' None/binding label | Capture a distinct optional toggle key; Backspace clears it; Escape cancels |
| Right Shift (default Menu Key) | Show or hide the settings panel; this replaces the previous Insert default |
| Misc > Menu > Menu key | Capture a distinct keyboard key; Escape cancels; no None binding is allowed |
| Menu Toggle screen button | Open or close the menu while the button option is enabled |
| Escape | Close the settings panel |
| Drag header | Move the menu; its position stays within the viewport |
| Tab / Shift+Tab | Move focus between visible controls |
| Left / Right | Adjust a focused slider |
| End | Stop callbacks and remove owned GUI and highlights |
| Menu controls | Change the settings on each page |

Chams color player characters through intervening objects using [Highlight](https://create.roblox.com/docs/reference/engine/classes/Highlight). TeamCheck excludes the same team when both players are non-neutral. Dead characters and characters beyond the configured camera distance are excluded.

Aim rotates the local camera toward the eligible player's Head, falling back to HumanoidRootPart. Initial acquisition selects the nearest projected target to the viewport center inside the circle. VisibilityCheck uses a [raycast](https://create.roblox.com/docs/reference/engine/classes/WorldRoot#Raycast); it applies to Aim. Visibility depends on client-streamed, queryable geometry. The camera update is bound after the standard camera render priority using [BindToRenderStep](https://create.roblox.com/docs/reference/engine/classes/RunService#BindToRenderStep).

Sticky Target keeps the chosen character across closer candidates and movement beyond the acquisition FOV, while it remains alive, eligible, and within the configured maximum camera distance. Temporary occlusion or an off-screen position pauses tracking without choosing a different opponent. Death, character replacement, removal, invalid team eligibility, range loss, input release or deactivation releases the lock. Without Sticky Target, nearest-target selection runs each frame.

Edit `Settings` and `Interface` at the top of the source, or use the menu. Defaults: FOV radius 120 viewport pixels, smoothness 35%, distance 1200 studs, MB2 activation, Sticky Target enabled, mobile button and Tracer disabled. C, F, End, Escape and Tab remain reserved; the currently selected Menu Key is also excluded from feature bindings. Insert has no default menu action now. Text input does not activate or rebind Aim.

Smoothness 0% snaps immediately. For nonzero percentages, `s = percentage / 100`, response is `2 + 28 * (1 - s)^2` per second and interpolation is `1 - exp(-response * dt)`. The applied dt is bounded to 0.1 seconds. Higher percentages move more slowly; 100% still moves. The FOV radius is a screen distance, not an angle.

Show FOV works independently of the Aimbot master toggle. FOV and Tracer each have an RGB picker (0-255 per channel), independent of Chams color. Tracer joins viewport center to the current projected, eligible target during active aiming, and hides when no usable target exists. Mobile lock is an alternative to holding the binding and resets on focus loss or master deactivation.

## Menu settings

| Setting | Implemented behavior |
| --- | --- |
| Menu Key | Default RShift. Required keyboard binding; conflicts with Aim/Loot/Players and reserved control keys are rejected. Escape cancels capture, and End can still unload during capture. |
| Watermark | Initially off. Shows `ROB RUSH / CLIENT` and the requested scale percentage. |
| Keybind List | Initially off. Shows registered Menu, Chams, Aimbot toggle/hold and Unload bindings with their current states. Optional Players/Loot bindings appear when assigned; mobile lock appears when available; close/focus hints appear while the menu is open. |
| Toggle Button | Initially off. An independent clickable screen button opens/closes the menu and remains accessible when the main panel is hidden. |
| Font | Default Inter. Dropdown choices: Inter, Gotham, Roboto and Source Sans. Regular/bold weights are preserved; existing text and newly created ESP labels use the selected FontFace. |
| Scale | Default 95%, range 65%-125%, one-percentage-point increments. The main panel, watermark, binding list and toggle button scale; viewport fit can reduce the effective size below the requested percentage. World-space ESP geometry is not scaled with the menu. |
| Unload | Stops the render binding, disconnects events, releases provider data/font registries and destroys all owned GUI/highlight objects. Queued event wrappers check the stopped state before acting. |

Menu key, font, scale and all menu switches participate in the session-profile save/load round trip. Changing a key updates hints and the binding list. The Menu Key is recognized even if the game marks that keyboard event processed, but does not toggle the menu while a text box has focus. This script does not suppress the game's own handling of the same physical key.

Font selection uses the documented [Font datatype and FontFace](https://create.roblox.com/docs/reference/engine/datatypes/Font). Inter's family URI is `rbxassetid://12187365364`, published in Roblox's [font announcement](https://devforum.roblox.com/t/fonts-in-creator-marketplace-81-new-fonts/2164977). Other families come from `Font.fromEnum` instead of guessed local paths. The selected asset ID and weight assignments are checked synthetically; actual client download, permissions, fallback and glyph rendering are not observed. The source does not install fonts or download a separate Lua UI library.

## Players

Enable the overlay with Players > Enabled. The optional key starts at None. Box, Name, Health Bar, Distance, Weapon and Inventory Worth start enabled; Corner Box and Box Fill start disabled. This switch controls the 2D overlay independently of the existing Chams switch.

| Component | Behavior |
| --- | --- |
| Box | Full rectangular outline, initially white |
| Corner Box | Eight short corner segments; enabling it disables Box and vice versa |
| Box Fill | Independent fill using Box color; default transparency 0.85 (15% opacity), adjustable on the right |
| Name | Player.Name username rather than DisplayName; initially white |
| Health Bar | Humanoid.Health / MaxHealth, clamped to 0-1; red-to-green fill; invalid or nonpositive maximum hides the bar |
| Distance | Rounded distance in studs from the current camera to Head/root; initially gray RGB(200, 200, 200) |
| Weapon | Name of a standard equipped Tool directly under Character; initially gray; N/A when no such Tool is available |
| Inventory Worth | Caller-supplied total/estimate, rounded to whole units; initially green RGB(110, 230, 110); N/A when unavailable |

Box, Name, Distance, Weapon and Inventory Worth each have independent RGB pickers. Changing a component or color updates existing overlays. TeamCheck and Max Distance are shared with the existing player/camera features. Local, unspawned, dead, non-eligible team members and out-of-range players are excluded. Aim's VisibilityCheck does not hide these 2D overlays behind walls.

The rectangle comes from [Model.GetBoundingBox](https://create.roblox.com/docs/reference/engine/classes/Model#GetBoundingBox). All eight corners are transformed with [CFrame.PointToWorldSpace](https://create.roblox.com/docs/reference/engine/datatypes/CFrame#PointToWorldSpace), projected through the current camera, and clipped across its near plane and viewport. Wholly behind-camera/off-screen, nonfinite, zero-sized and subpixel rectangles are rejected. The near-plane depth is `max(0.01, abs(Camera.NearPlaneZ))`. Bounds can include accessories/equipped objects and are not claimed to be a game-specific hitbox.

Player ESP updates after this script's camera-aim update in the same render callback. Labels are positioned inside screen bounds; the health bar moves to the other side or inside when the left margin is unavailable. At most the nearest 256 eligible candidates are examined and 128 visible overlays drawn per frame; the status shows `(capped)` when work is truncated. Views are removed on disable, missing camera, death, loss of eligibility, range/visibility loss or player removal, and all owned UI is removed by End. Performance and real engine alignment have not been measured.

### Inventory-worth dependency

The script does not infer a player's entire inventory from equipped Tools, guessed attributes, loot prices or a partially replicated Backpack. The `Weapon` label identifies an observable Tool and does not prove that custom weapon frameworks are supported.

The returned controller exposes `SetInventoryWorth(player, value)` as this script's internal input. It accepts a current Player Instance and a finite number from 0 to 1e12, or nil to clear the value. Zero displays as `Worth: 0`; unavailable displays as `Worth: N/A`. Invalid updates leave the previous total intact, and calls after Stop are rejected. The provider owns the source, completeness, units, estimate accuracy and updates; the script does not independently verify them.

Valuations are bound to the Player instance and current Character and expire on character replacement or player removal. Genuine complete inventory valuation for Rob Rush is still a missing data source, marked with `-- NEED:` at source line 334. The display and typed input are implemented; game-specific price acquisition remains missing.

## Loot ESP

Defaults: disabled, green RGB(80, 230, 110), optional key None, maximum distance 300 studs from the current camera. The cropped reference gives no minimum-value default; **0** was selected as the unfiltered setting. Use Visuals > Loot ESP > Enabled to turn it on. The color swatch opens an independent RGB picker.

Automatic mode examines immediate Workspace children for standard [Tool](https://create.roblox.com/docs/reference/engine/classes/Tool) objects with a BasePart named Handle. It highlights the Handle using [Highlight.AlwaysOnTop](https://create.roblox.com/docs/reference/engine/classes/Highlight#DepthMode), including through occluding geometry. Equipped/inventory Tools, nested folders, arbitrary Parts/Models, NPCs and decorations are not automatically classified as loot. Moving or removing a detected item updates its highlight on the next refresh (0.2-second interval).

observed: The implementation uses standard Tool/Handle structure and does not read guessed Price/Value attributes. derived: A loose Tool is a generic item candidate; this does not prove that Rob Rush's actual loot uses this representation. Only objects replicated into this client can be displayed.

Automatic Tool prices are **unknown**, never fabricated as zero. Unknown prices are allowed only while Min Value is 0; any positive minimum excludes them. A genuine supplied price of zero is a separate, valid value. Known values use an inclusive `value >= minimum` comparison. Distances use BasePart positions or Model pivots and include the exact maximum boundary.

For authentic game-specific objects and prices, configure `InitialLootEntries` near the start of the same Lua file, or call the returned controller's `SetLootEntries(entries)` function. This is an internal renderer input defined by this script, not an assumed Rob Rush API:

| Input | Meaning |
| --- | --- |
| Dense array of records | Replace automatic discovery with the explicit snapshot |
| Record Object | Real BasePart or Model Instance |
| Record Value | Finite number from 0 to 1e12, or nil for unknown |
| Empty array `{}` | Configured explicit source containing zero items |
| nil | Return to automatic dropped-Tool discovery |

Each record may contain only Object and Value. Types, dense array indices, duplicates and numeric bounds are validated before use; malformed updates leave the previous source intact. Records are copied, so later source-table edits require another setter call. The provider owns object membership and value updates. Rendering does not modify or destroy the supplied objects. Calls after Stop are rejected. The `-- NEED:` comment at source line 48 names the missing real-item/value integration.

The renderer accepts up to 1000 explicit records. Auto mode examines up to 4096 root children and gathers at most 1000 Tool candidates. It draws up to 128 nearest eligible loot highlights, reduced if necessary to keep its player-plus-loot allocation within 200. Status includes `(capped)` when a scan/display limit is reached; other game-owned effects and actual engine rendering capacity are not measured. The menu exposes distance 10-3000 studs and threshold 0-100000; configuration validates distance up to 10000 and values up to 1e12.

Source status distinguishes Off, missing camera, auto Tools with unknown prices, exclusion by a positive minimum, an explicit empty source, and an eligible/display count. The optional key cannot conflict with Aim's binding or the reserved menu keys. Backspace clears it. Live Rob Rush loot discovery and genuine price acquisition remain unverified without its actual item schema.

## Explicitly unavailable game-specific features

`LockWhileAiming` has no actual ADS-state source. No Recoil, No Spread, Full Auto, Instant Equip, Rapid Fire, Fire Rate, Auto Fire/keybind, Auto Fire Distance, Shoot Knocked and Auto Fire Uses FOV have no supplied weapon/firing/knocked-state contract. Their menu controls are disabled and carry an `UnavailableReason` attribute. The displayed 115%, 300 studs and None are read-only reference values, not observed weapon settings or applied effects.

No guessed remote, weapon module, ADS attribute, firing function, or always-successful adapter is included. Source line 1033 marks the dependency with `-- NEED:`. Connecting these features requires a documented, available weapon/ADS API or matching source for a permitted integration. Their runtime implementation remains missing in this delivery.

Targets use standard Player/Character/Humanoid objects. NPC discovery, custom faction or character systems, and game-specific weapon behavior have no supplied contract and are not integrated. Camera movement alone does not establish server-side shot behavior.

## Verification

observed: 2026-12-18 22:12:10 UTC, Windows PowerShell, workspace `C:\Users\ПК\Documents\Codex\2026-12-19\make-a-lua-script-for-this-2`.

| Requested item | Status | Artifact or gap |
| --- | --- | --- |
| Client Luau source with Chams, camera Aim, GUI, and cleanup | complete | `client_visuals_aim.lua` |
| Single runtime file and unchanged base frame | complete | `client_visuals_aim.lua`; frame dimensions at line 672, scale defaults at line 44 |
| Named config list/input and Create/Delete/Load/Save | complete | Session-only records and GUI from line 1273, name validation at line 1338, CRUD from line 1351 |
| Menu Key, watermark, binding list, toggle button, font, 95% scale, Unload | complete | Font helpers from line 128, binding list at line 747, Menu controls at line 1218 |
| Hold/rebind, smoothness, Sticky Target, mobile manual lock | complete | Settings at line 5, target ownership at line 599, input from line 1423 |
| FOV 120px, independent RGB colors, target Tracer | complete | Settings at line 5; RGB picker from line 994 |
| Loot ESP controls, green picker, optional None binding, 300-stud distance, Min Value | complete | Visuals > Loot ESP in `client_visuals_aim.lua` |
| Generic dropped-Tool discovery and explicit valued-object rendering | complete | Source setter at line 463; discovery/filter/render path from line 492 |
| Player ESP toggle/bind, full/corner/fill boxes, username, health, distance, Tool and colors | complete | Projected bounds at line 253, renderer at line 345, Players controls at line 1113 |
| Inventory-worth display, zero/unknown distinction and typed input | complete | `SetInventoryWorth` at line 335 |
| Genuine complete inventory valuation in Rob Rush | missing | Requires an actual complete valuation source; displayed as N/A when unavailable |
| Authentic Rob Rush loot classification and prices | partial | Generic Tool fallback exists; real game item/value schema is missing |
| ADS and Gun Mods menu groups | partial | Grouping present; controls explicitly disabled |
| Actual ADS recognition and all listed weapon/Auto Fire effects | missing | Requires the game's real ADS, weapon, firing and knocked-state contract |
| Verified visual reproduction inside Roblox | partial | Synthetic preview inspected; real engine render unavailable |
| Live Rob Rush integration | partial | Source supplied; execution interface and actual game behavior unavailable |
| Studio project | out of scope | Not requested |

| Named check / stage | Status | Evidence |
| --- | --- | --- |
| Static review | passed | Final source read back; GUI constructors, controls, bounds, profile snapshots and cleanup inspected |
| Build / Luau compilation | passed | Luau 0.751 compiler, 78 KB bytecode, exit 0 |
| Behavioral run / synthetic API fixture | passed | 88 checks, exit 0; `work/named-configs-checks.txt` |
| Profile save/load round trip | passed | Named snapshots created, selected, saved, changed/reset and loaded; restored settings and displayed values checked |
| Layout illustration / reference comparison | passed | Configs preview generated and read back beside the supplied reference; list/input and two button rows present in the preserved frame; synthetic only |
| Font family configuration | passed | Published Inter ID and regular/bold FontFace assignments exercised in the fixture |
| Actual Roblox font download/rendering | not run | Requires a real client session and asset resolution |
| Scale drag regression | passed | Archived source reproduces failure with the current fixture; fixed source passes the same expected 105% drag outcome |
| Runtime observation / live Rob Rush | blocked | Requires access to the actual game client and its supported Lua execution entry point |
| Visual comparison / real rendering | not run | Fixture does not render |
| Server acceptance | not run | No real shots or server requests exercised |
| Signing | not applicable | Source artifact |

Protection response: **not exercised**. No protection-response or performance claims were tested.

synthetic: All prior 35 targeting/lifecycle/menu checks remain in the suite. Thirteen additional checks cover loot defaults, dropped-Tool discovery versus scenery/equipped items, inclusive range and value boundaries, movement/removal/camera loss, unknown prices versus genuine zero, explicit Part/Model rendering, source snapshots/empty/auto distinctions, atomic malformed-input rejection, independent RGB updates, key capture/conflicts/chat/clear, nearest-item caps, profile save/load, invalid settings and overlapping popup layering. Full owned-effect cleanup is asserted. The earlier baseline changes for 120px FOV and percentage smoothness remain unchanged.

synthetic: Eighteen Player ESP checks exercise defaults/colors, exclusions and through-wall display, exclusive box modes/independent fill, per-component switches, five RGB pickers, health ratio/invalid denominator, equipped Tool changes, inventory unknown/zero/invalid data, key conflicts/chat/clear, analytic perspective rectangles and rotated bounds, near-plane/viewport clipping, degenerate/nonfinite geometry, respawn/camera/removal lifetime, ordering after camera aim, profile round trips, invalid configuration, error cleanup and nearest-player caps. The perspective fixture uses a controlled +Z-forward projection with known focal length; it is a math fixture, not a reconstruction of Roblox internals.

synthetic: Twelve Menu checks cover the requested defaults, processed-key/text-focus behavior, key capture and conflicts, watermark info, complete binding/state updates, screen-button reopening, font propagation to current/future text, one-percent scale steps and viewport fit, profile round trip, unload with queued callbacks, and invalid settings. Prior expectations were updated explicitly for Right Shift, 95%, Inter and initially disabled optional interface panels.

synthetic: Ten named-config checks cover empty/disabled actions, normalized sorting and selection, independent snapshots and Save, deletion/neighbor selection, invalid type/UTF-8/length/control inputs, duplicate names, literal markup and bounded Unicode, the 32-record scrolling limit and capacity recovery, Enter/text-focus behavior, row/handler reuse and font propagation, and empty storage after Unload. Existing round-trip checks now create a named config through the actual input and Create button before resetting/loading.

observed: The first attempt to pipe check output into a relative `Tee-Object` path failed because the runner temporarily changes directory: the sink resolved as `outputs/work/named-configs-checks.txt`, which did not exist. This was an output-path failure, not a recorded source/test failure. Resolving the log path before invoking the runner fixed it. The subsequent compile and all 88 checks exited 0.

observed: The first expanded run failed in `watermark shows menu info and follows its switch and scale`: `./client_visuals_joined_checks.luau:2696: assertion failed!` while checking the requested 105% result, exit 1. derived: Scale changed the slider's own position/width during the drag. The source now fixes the coordinate mapping at gesture start; the fixture also expresses pointer motion against that starting geometry. The archived pre-fix source still fails this condition with the corrected fixture, while the delivered source passes all 78 checks. The archived source is `work/client-before-scale-drag-fix.lua` (SHA256 `9f5049de6371314d1128eb613b5797b8b186d235cecb59fd60e39be5aba2cb26`); its expected-failure log is `work/scale-drag-regression-before-fix.txt`.

Camera projection, raycasts, signals, geometry, fonts and CFrame interpolation are stand-ins. These checks do not prove real engine or Rob Rush behavior. Actual font loading/glyph metrics, UI scaling/hit testing, physical mobile input, cursor unlocking, Roblox keyboard dispatch, deferred-event rerun timing, and frame timing remain untested. Bindings use documented [EnumItem](https://create.roblox.com/docs/reference/engine/datatypes/EnumItem) data; touch capability and input events use [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService). The interface also uses [GuiObject](https://create.roblox.com/docs/reference/engine/classes/GuiObject), [UIScale](https://create.roblox.com/docs/reference/engine/classes/UIScale), [GuiService.SelectedObject](https://create.roblox.com/docs/reference/engine/classes/GuiService#SelectedObject), and [GuiButton.Modal](https://create.roblox.com/docs/reference/engine/classes/GuiButton#Modal).

## Reproduce the local checks

Use the official [Luau 0.751 Windows release](https://github.com/luau-lang/luau/releases/tag/0.751), extracted into `work\luau-0.751`. The downloaded `luau-windows.zip` SHA256 was verified against its release metadata:

```text
07381c4c45006cbf4e26082729163ad89a7dea41430430c5dbb1322ab99e1752
```

Run from the workspace directory in PowerShell:

```powershell
& '.\outputs\checks\run_checks.ps1' -LuauDirectory '.\work\luau-0.751' -WorkDirectory '.\work' -ExportLayout
& '.\outputs\checks\render_preview.ps1' -LayoutPath '.\work\menu-layout.json' -OutputPath '.\outputs\menu-preview.png'
& '.\outputs\checks\render_preview.ps1' -LayoutPath '.\work\loot-menu-layout.json' -OutputPath '.\outputs\loot-menu-preview.png'
& '.\outputs\checks\render_preview.ps1' -LayoutPath '.\work\players-menu-layout.json' -OutputPath '.\outputs\players-menu-preview.png'
& '.\outputs\checks\render_preview.ps1' -LayoutPath '.\work\menu-settings-layout.json' -OutputPath '.\outputs\menu-settings-preview.png'
& '.\outputs\checks\render_preview.ps1' -LayoutPath '.\work\configs-menu-layout.json' -OutputPath '.\outputs\configs-menu-preview.png'
```

observed: In this update, the runner with `-ExportLayout` and the Configs renderer command exited 0; `Synthetic API behavioral checks passed: 88`. All five layouts were exported, and `configs-menu-preview.png` was generated and read back. The four previous preview PNGs were retained; their rendering commands passed in the prior update. The successful logged check command used an absolute sink:

```powershell
$taskLog = Join-Path (Get-Location) 'work\named-configs-checks.txt'
& '.\outputs\checks\run_checks.ps1' -LuauDirectory '.\work\luau-0.751' -WorkDirectory '.\work' -ExportLayout | Tee-Object -FilePath $taskLog
```

The runner compiles the delivered source with `luau-compile.exe --null`, embeds those exact source bytes in the fixture, and executes the fixture with `luau.exe`. It uses relative input filenames because this Windows Luau CLI failed to open the Unicode absolute workspace path. Generated checks stay in `work`.

The prior verification records are retained in `work/readme-before-reference-menu.md`, `work/readme-before-universal-aim.md`, `work/readme-before-loot-esp.md`, `work/readme-before-player-esp.md`, `work/readme-before-menu-settings.md`, and `work/readme-before-named-configs.md`.

Final source SHA256:

```text
42c60a8cb14c833e169199deeaf849d9bbdd66ce96aab5fc712f1c0bd28b5b02
```
