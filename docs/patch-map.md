# Kinea patch map

One row per user-facing **feature** (what a settings toggle would switch); each feature names the patches and overlay files behind it. Patch paths are under `patches/<package>/<series>/`: every series of a package (e.g. `plasma-desktop/6.7` and `6.8`) has the same patches under the same numbers. KWin effects are under `kwin-effects/<KWin series>/` (`kinea_popupslide` under `kwin-effects/shared/`).

Defaults are what most users are comfortable with; the livelier variants stay available as options.

## Fixes and performance

| ID | Feature | Patches / files | Default | Upstream candidate |
|---|---|---|---|---|
| F1 | Popups show their frame at once, content fades in when ready (instant feedback) | `plasma-desktop/0009`, `plasma-workspace/0003` | On | Maybe (behaviour change) |
| F2 | Hidden popups drop their transient parent instead of disabling content (calendar close 298 → 26 ms) | `plasma-desktop/0008` | On | Yes |
| F3 | Clock calendar resets on show/hide only when it moved | `plasma-workspace/0002` | On | Yes |
| F4 | Frame textures cached by content (fewer re-renders) | `kf6-ksvg/0001` | On | Yes |
| F5 | KSvg disk-cache saves held back while the user interacts | `kf6-ksvg/0002` | On | Maybe |
| F6 | Tooltips keep the floating gap to a floating panel | `libplasma/0001` | On | Yes |
| F10 | Tooltips of a side panel next to a full-width top/bottom panel line up with their icon (Plasma placed them from a guessed panel position, off by the other panel's thickness) | `libplasma/0003` | On | Yes |
| F7 | Fit-content panels resize their window rarely (smooth length changes; makes the KWin fit-content race rarer) | `plasma-desktop/0013` | On | Maybe (side effect: invisible click strip past panel ends) |
| F9 | Applet popups (and the system tray's) stay clear of every panel on their screen, not only their own | `plasma-desktop/0027`, `plasma-workspace/0009`, `Kinea.Popups` (kinea-qml `popups.cpp`) | On | Yes (stock already does it for the panel settings window) |
| F11 | The tray's expander arrow turns and cross-fades with Animators (render thread), at the full frame rate while the GUI thread shows the popup (was 2–3 steps on the first open after a restart) | `plasma-workspace/0011` | On | Yes |

## Feedback

| ID | Feature | Patches / files | Default | Notes |
|---|---|---|---|---|
| B1 | Task icons shrink to 85% while pressed (always fully, then spring back) | `plasma-desktop/0001`, `0005` | On | |
| B2 | Panel buttons (Kickoff, clock, …) get hover/press/open backgrounds and shrink while pressed | `plasma-desktop/0002`, `0012`, `0029`, `0031` | On | Since `0.1.0-18`: a neutral rounded rectangle in the panel's text colour (hover 8%, open 11%, pressed 14%; ~50 ms in, ~150 ms out), not the theme's `widgets/tasks` frame. `0031`: only filling the panel's length excludes an applet (media player, weather, kscreen fill its thickness); single-button full-representation applets (Show Desktop/Minimize All, Trash, Activity Manager, Icon, Keyboard Layout, Input Method, Dashboard) are included by name |
| B3 | Tray icons get hover/press/open backgrounds; press feedback on the arrow | `plasma-workspace/0001`, `0010` | On | Same look as B2 (`HoverBackground.qml`); the arrow is "open" for the hidden-items popup and hidden items' popups |
| B4 | Task frames fade between states and on hover | `plasma-desktop/0003`, `0007`, `0028` (shader mix) | On | `0028`: the two frames are mixed by a shader (`shaders/taskcrossfade.frag`), so translucent frames (Breeze) don't flicker; its texture sources are in-tree items in a Loader that loads only while a fade runs (shutdown crashes otherwise) |
| B5 | Starting tasks pulse instead of showing a busy spinner | `plasma-desktop/0006` | On | Only the task manager's spinner; the cursor's launch feedback is untouched |

## Motion

| ID | Feature | Patches / files | Default | Options |
|---|---|---|---|---|
| M1 | Applet popups slide in/out (no fade), clipped under the panel | `plasma-desktop/0010`, `plasma-workspace/0004`, effect `kinea_popupslide` | On, **from just beyond the panel** | "From the screen edge" |
| M2 | Menus and tooltips fade in with OutCubic instead of linear | effect `fadingpopups` (same id as stock) | On | |
| M3 | Unpinned tasks open/close animated (room grows, icon slides in from the screen edge) | `plasma-desktop/0014` | On | Looks smooth only with F7 |
| M4 | Minimize toward the task icon / restore (OutQuint) | effect `squash` (same id as stock) | On, **no overshoot** | "Small bounce when restoring" |
| M5 | Maximize/restore stretch with OutQuint | effect `maximize` (same id as stock) | On, **350 ms** | "Slower" (500 ms) |

## Visual tweaks

| ID | Feature | Patches / files | Default | Notes |
|---|---|---|---|---|
| V1 | Task icons shown at one visual size (padding and contrast compensated) | `plasma-desktop/0011` | On | Changes how icon themes look; own toggle |
| V2 | State indicator pill instead of full backgrounds | `plasma-desktop/0004` | Theme decides | Only with styles that set `hint-qml-indicator` (the Kinea Plasma Style); Breeze keeps stock backgrounds |
| V3 | No style line under a button whose popup is open (B2/B3 background marks it) | `plasma-desktop/0030`, `plasma-workspace/0010` | On | Only while B2 resp. B3 is on, so an open popup is always marked |

## Behaviour (opt-in: off by default, left alone by the presets and the first-run guide)

| ID | Feature | Patches / files | Default | Notes |
|---|---|---|---|---|
| T1 | Clicking a minimized window's task brings it to that panel's screen before restoring it | `plasma-desktop/0026` | Off | Wayland only. The task manager's backend binds `org_kde_plasma_window_management` itself (libtaskmanager has no request; it is a system library, not in the overlay) and sends `send_to_output` for the window's uuid. Only the single-task click; groups, Alt+Tab, Meta+number unchanged |

## Dependencies

Two kinds: **build order** (a patch is written on top of another, so the series must apply in order; all patches are always compiled in) and **toggle** (what the settings app must enforce at runtime).

| Toggle dependency | Why |
|---|---|
| M1 off ⇒ popups ask KWin for its stock slide again (`animated: true`) and `fadingpopups` stops excluding `appletPopup` | `0010`/`pw 0004` turn the stock slide off for our effect; without our effect the popups would not animate at all |
| M3 on ⇒ F7 recommended (warn, don't force) | Without F7 the panel window is resized every frame and stutters |
| V2 needs B4 | The pill's states come from the frame logic of `0003`/`0007` |

| Build order | |
|---|---|
| `0005` on `0001` | Rewrites the press shrink |
| `0006` on `0005` | The pulse uses the press animations and the icon handoff |
| `0004`, `0007` on `0003` | Frame state logic |
| `0012` on `0002` | Resizes the hover background |
| `0009`, `0010` on `0008` | Same file, `CompactApplet.qml` |
| `0014` on `0011`, `0006` | Same delegate (`Task.qml`), icon handoff |
| `kf6-ksvg/0002` on `0001` | Same plugin |

## Settings keys (`~/.config/kinearc`, `[Features]`, default `true` except T1)

| ID | Key | Switch patch | Off = |
|---|---|---|---|
| F1 | `InstantPopups` | `plasma-desktop/0022`, `plasma-workspace/0006` | content goes into the popup at once, no fade |
| F2 | `FasterPopupClosing` | `plasma-desktop/0023` | stock QTBUG-146992 workaround (content disabled while hidden) |
| F3 | `CalendarKeepsPlace` | `plasma-workspace/0007` | calendar resets on every show/hide |
| F4 | `FewerRedraws` | `kf6-ksvg/0003` (C++, `kineasettings.cpp`) | textures loaded by image, as in stock KSvg |
| F5 | `DeferThemeCacheSaves` | `kf6-ksvg/0003` | disk cache saves never held back |
| F6 | `FloatingTooltips` | `libplasma/0002` (C++, `kineasettings.cpp`) | tooltips attached to the panel |
| F10 | `SidePanelTooltips` | `libplasma/0003` (C++, `kineasettings.cpp`) | tooltips placed from Plasma's guess of the panel's position, as in stock |
| F7 | `SmoothPanelResizing` | `plasma-desktop/0021` (shell package) | window resized with the content, no spare room |
| B1 | `TaskPressShrink` | `plasma-desktop/0015` | no press shrink |
| B2 | `PanelButtonFeedback` | `plasma-desktop/0020` | no hover/press background or shrink on panel buttons |
| B3 | `TrayFeedback` | `plasma-workspace/0005` | no tray hover/press background, arrow doesn't shrink |
| B4 | `TaskStateFades` | `plasma-desktop/0016` | task frame switches at once |
| B5 | `LaunchPulse` | `plasma-desktop/0018` | stock busy indicator over starting tasks |
| M1 | `PopupSlide` | `plasma-desktop/0024`, `plasma-workspace/0008` | popups ask for KWin's stock slide again; **also turn the `kinea_popupslide` effect off** (kwinrc `[Plugins]`) |
| M3 | `TaskOpenClose` | `plasma-desktop/0019` | tasks appear/disappear at once |
| F9 | `PopupsAvoidPanels` | `plasma-desktop/0027`, `plasma-workspace/0009` | popups only kept within the screen and clear of their own panel |
| V1 | `EvenIconSizes` | `plasma-desktop/0017` | stock snapped icon sizes, nothing measured |
| V3 | `HideOpenPopupLine` | `plasma-desktop/0030`, `plasma-workspace/0010` | the style's open-popup line (CompactApplet `expandedItem`, tray `CurrentItemHighLight`) shows |
| T1 | `RestoreOnClickedScreen` (default `false`) | `plasma-desktop/0026` | on: minimized windows come to the clicked panel's screen |

## KWin effect options (`~/.config/kwinrc`, group `[Effect-<id>]`)

Read by the effects through their config schema (`contents/config/main.xml`; without one KWin's `readConfig` only returns defaults). Applied when the effect is reconfigured (`org.kde.kwin.Effects.reconfigureEffect <id>`) or reloaded.

| ID | Effect id | Option | Default | Other values |
|---|---|---|---|---|
| M1 | `kinea_popupslide` | `Distance` | `Panel`: out of the popup's panel, starting just hidden behind it | `ScreenEdge`: from fully off screen, nearest screen edge |
| M2 | `fadingpopups` | `KineaMotion` | `true`: OutCubic fade-in | `false`: stock linear |
| M4 | `squash` | `KineaMotion` | `true`: Kinea's minimize/restore | `false`: KWin's stock Squash (embedded) |
| M4 | `squash` | `RestoreOvershoot` | `false`: lands on OutQuint alone | `true`: bounce ~10 px past the spot |
| M5 | `maximize` | `KineaMotion` | `true`: OutQuint | `false`: stock OutCubic, 250 ms |
| M5 | `maximize` | `Duration` | `350` ms | any (Kinea motion only) |

`fadingpopups` leaves applet popups to Kinea's slide only while `kinea_popupslide` is loaded (`effects.isEffectLoaded`); otherwise it fades them as in stock.

Not switchable: V2 (decided by the theme). The C++ plugins (F4–F6) read `kinearc` through a small helper, `kineasettings.cpp`, in each plugin: values kept in atomics (FrameNode reads them on the render thread), updated live by a KConfigWatcher on the main thread, never deleted at exit.

## How the switches work

Every feature can be switched at runtime, without rebuilding:
- QML patches read Kinea's settings module from the overlay (`org.eggnos.kinea`, `src/kinea-qml`), backed by `~/.config/kinearc` with live updates.
- C++ patches read `kinearc` through `kineasettings.cpp` in each plugin (see above).
- The KWin effects read their own options from `kwinrc` (`[Effect-<id>]`), applied with a KWin reconfigure. The effects that replace a stock effect under the same id have a `KineaMotion` option to behave exactly like stock, because unloading them would turn the effect off entirely instead of switching back to stock.
