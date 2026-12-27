# Kinea patch map

One row per user-facing **feature** (what a settings toggle would switch); each feature names the patches and overlay files behind it. Patch paths are under `patches/<package>/<series>/`: every series of a package (e.g. `plasma-desktop/6.7` and `6.8`) has the same patches under the same numbers (one that a newer version no longer needs is left out, its number stays unused). KWin effects are under `kwin-effects/<KWin series>/` (`kinea_popupslide` under `kwin-effects/shared/`).

Defaults are what most users are comfortable with; the livelier variants stay available as options.

## Fixes and performance

| ID | Feature | Patches / files | Default | Upstream candidate |
|---|---|---|---|---|
| F1 | Popups show their frame at once, content fades in when ready (instant feedback) | `plasma-desktop/0009`, `plasma-workspace/0003` | On | Maybe (behaviour change) |
| F2 | Hidden popups drop their transient parent instead of disabling content (calendar close 298 → 26 ms) | `plasma-desktop/0008` | On | Yes |
| F3 | Clock calendar resets on show/hide only when it moved | `plasma-workspace/0002` | On | Yes |
| F4 | Frame textures cached by content (fewer re-renders) | `kf6-ksvg/0001`, `0004` | On | Yes |
| F5 | KSvg disk-cache saves held back while the user interacts | `kf6-ksvg/0002` (6.29 only) | On; not there from KDE Frameworks 6.33 | No: KSvg 6.33 keeps its cache in memory and saves nothing |
| F6 | Tooltips keep the floating gap to a floating panel | `libplasma/0001` | On | Yes |
| F10 | Tooltips of a side panel next to a full-width top/bottom panel line up with their icon (Plasma placed them from a guessed panel position, off by the other panel's thickness) | `libplasma/0003` | On | Yes |
| F7 | Fit-content panels resize their window rarely (smooth length changes; makes the KWin fit-content race rarer) | `plasma-desktop/0012` | On | Maybe (side effect: invisible click strip past panel ends) |
| F9 | Applet popups (and the system tray's) stay clear of every panel on their screen, not only their own | `plasma-desktop/0025`, `plasma-workspace/0009`, `Kinea.Popups` (kinea-qml `popups.cpp`) | On | Yes (stock already does it for the panel settings window) |
| F11 | The tray's expander arrow turns and cross-fades with Animators (render thread), at the full frame rate while the GUI thread shows the popup (was 2–3 steps on the first open after a restart) | `plasma-workspace/0011` | On | Yes |
| F12 | Frames drawn as one image (buttons and others composed over their border) keep their outer bottom and right edges at fractional scales (KSvg's framePixmap() lost the last device pixel row or column when a border's start rounded up; the plugin renders these images itself at fractional scales, whole scales and frames with an overlay unchanged). Not switchable | `kf6-ksvg/0005` | On | Yes (in KSvg's FrameSvgPrivate::paintBorder) |

## Feedback

| ID | Feature | Patches / files | Default | Notes |
|---|---|---|---|---|
| B1 | Task icons shrink to 85% while pressed (always fully, then spring back) | `plasma-desktop/0001`, `0005` | On | |
| B2 | Panel buttons (Kickoff, clock, …) get hover/press/open backgrounds and shrink while pressed | `plasma-desktop/0002`, `0011`, `0027`, `0029` | On | Since `0.1.0-18`: a neutral rounded rectangle in the panel's text colour (hover 8%, open 11%, pressed 14%; ~50 ms in, ~150 ms out), not the theme's `widgets/tasks` frame. `0029`: only filling the panel's length excludes an applet (media player, weather, kscreen fill its thickness); single-button full-representation applets (Show Desktop/Minimize All, Trash, Activity Manager, Icon, Keyboard Layout, Input Method, Dashboard) are included by name |
| B3 | Tray icons get hover/press/open backgrounds; press feedback on the arrow | `plasma-workspace/0001`, `0010` | On | Same look as B2 (`HoverBackground.qml`); the arrow is "open" for the hidden-items popup and hidden items' popups |
| B4 | Task frames fade between states and on hover | `plasma-desktop/0003`, `0007`, `0026` (shader mix), `0037` (hover at longDuration; minimize/restore fade from the original state), `0038` (the frames show again before the shader is unloaded: no frame without a background at the end of a fade) | On | `0026`: the two frames are mixed by a shader (`shaders/taskcrossfade.frag`), so translucent frames (Breeze) don't flicker; its texture sources are in-tree items in a Loader that loads only while a fade runs (shutdown crashes otherwise) |
| B5 | Starting tasks pulse instead of showing a busy spinner (the icon breathes between 105% and 95%, fading in and out of the breath) | `plasma-desktop/0006`, `0035` | On | Only the task manager's spinner; the cursor's launch feedback is untouched |

## Motion

| ID | Feature | Patches / files | Default | Options |
|---|---|---|---|---|
| M1 | Applet popups slide in and out (OutQuint both ways: fast start, slow end), no fade, clipped under the panel; popups with no panel next to them (Klipper's Meta+V popup at the pointer, desktop widgets' popups) grow from 0.8 and fade in at the pointer, and shrink and fade back into it | `plasma-desktop/0010`, `plasma-workspace/0004`, effect `kinea_popupslide` | On, **from just beyond the panel** | "From the screen edge" |
| M2 | Menus and tooltips fade in with OutCubic instead of linear | effect `fadingpopups` (same id as stock) | On | |
| M3 | Unpinned tasks open/close animated (room grows, icon slides in from the screen edge) | `plasma-desktop/0013` | On | Looks smooth only with F7 |
| M4 | Minimize toward the task icon / restore (OutQuint) | effect `squash` (same id as stock); the parts of a minimize start together and take equally long, so KWin ends them in the same frame (a fade that ends first shows the window again at its icon) | On, **no overshoot** | "Small bounce when restoring" |
| M5 | Maximize/restore stretch with OutQuint | effect `maximize` (same id as stock) | On, **350 ms** | "Slower" (500 ms) |

## Visual tweaks

| ID | Feature | Patches / files | Default | Notes |
|---|---|---|---|---|
| V2 | State indicator pill instead of full backgrounds | `plasma-desktop/0004` | Theme decides | Only with styles that set `hint-qml-indicator` (the Kinea Plasma Style); Breeze keeps stock backgrounds |
| V3 | No style line under a button whose popup is open (B2/B3 background marks it) | `plasma-desktop/0028`, `plasma-workspace/0010` | On | Only while B2 resp. B3 is on, so an open popup is always marked |

## Behaviour (opt-in: off by default, left alone by the presets and the first-run guide)

| ID | Feature | Patches / files | Default | Notes |
|---|---|---|---|---|
| T1 | Clicking a minimized window's task brings it to that panel's screen before restoring it | `plasma-desktop/0024` | Off | Wayland only. The task manager's backend binds `org_kde_plasma_window_management` itself (libtaskmanager has no request; it is a system library, not in the overlay) and sends `send_to_output` for the window's uuid. Only the single-task click; groups, Alt+Tab, Meta+number unchanged |

## Experimental (opt-in: off by default, left alone by the presets and the first-run guide; may change or go away)

| ID | Feature | Patches / files | Default | Notes |
|---|---|---|---|---|
| X1 | Edit mode: widget explorer as a sidebar inside the desktop window, sliding in with the edit mode zoom | `plasma-desktop/0030`, `0032` | Off | Replaces the explorer's `PlasmaCore.Dialog` (creating and exposing that window blocked the GUI thread 30 to 50 ms a few times during the zoom: 0 to 2 desktop frames out of 12). The page loads once the slide and the zoom have settled (`FrameAnimation`, two frames; see 0032) and fades in; in the sidebar its scroll bar is computed from the model count (three columns, fixed cell height) so the grid doesn't narrow while fading in; dragging dims the whole sidebar once. Edit mode stays on when it closes; it closes when edit mode ends some other way (`showingDesktop` off, no focus window, D-Bus), where the stock dialog stays open. `DesktopEditMode.qml` exposes `zooming` |
| X2 | Edit mode: a panel's settings shown in the desktop window, sliding out from behind the panel with the zoom | `plasma-desktop/0031`–`0033` | Off | Plasma's `PanelConfigView` (C++, created and deleted per opening) still holds the page, so its state stays right (`panelBeingConfigured`, autohide, closing on focus loss and edit mode end), but shows nothing (no background or borders, `animated: false`, `WindowTransparentForInput`); the page reparents its four parts to a holder and hands it over through `kinea/EditModeHandoff.qml` (QML singleton). `Desktop.qml` (`panelSettings`) places it as the window would be (toolbox / panel centre, free area, 4 px or ruler thickness + 4). Since 0033: the frame waits (hidden) until the page's size is the same two frames in a row (at most 12; the page can first measure 562 px tall, then 490 in the VM), then slides in with X/Y Animators (they keep moving on the render thread if the GUI thread is busy) while the content fades in and the desktop makes room; opened with edit mode, the content waits for the zoom. The frame follows the page's size while open. The empty `PanelConfigView` keeps its borders off (Plasma's `updateBorders` turns them all on for windows with a margin, which gave it a background margin, shadow and blur). Stock: KWin slides the window during the zoom, 6–7 of 12 zoom frames in the VM; with X2 11–12 |
| X1, X2 | Edit mode motion while X1 or X2 is on: zoom, sidebar and panel settings with OutQuint over 1.75 × `longDuration` (350 ms by default) | `plasma-desktop/0032` | With X1 or X2 | One source (`kinea/EditModeMotion.qml`, singleton) so the three move together; with both off the zoom is stock (InOutQuad, `longDuration`). The edit mode loader's unload timer (stock: fixed 200 ms) follows the duration, or the zoom back is cut short. Pages and content load and show once the motion has settled (`kinea/MotionSettle.qml`: 70% of the time, when OutQuint has under 0.3^5 of the way left), not at its last frame |
| X3 | Smooth icon sizes: task icons follow the panel's thickness continuously (thickness minus the task's margins across it, the margins at most a third of it, times a factor of 0.8–1.1, in whole device pixels) instead of snapping to standard sizes; one factor for every icon | `plasma-desktop/0034`, `0036` (scaled-down icons through a mipmapped layer) | Off | Stock (Breeze) jumps 22 → 32 px at a 48 px panel and 32 → 48 at 64, and gives 16 px icons at 32–36 px but 22 at 28–30 (it shrinks the margins only below a 16 px box); X3 matches stock at 48, 64 and 80. `IconRenderSize` picks the size to draw at: SVG the wanted size; raster the smallest file size at least as big (scaled down), or the largest one (shown smaller, never scaled up). Not in the group popup. Replaces the former V1 "Even icon sizes" (per-icon artwork measurement), removed in 1.2.0 |
| X4 | System center: the system tray becomes segments (notifications while unread or Do Not Disturb; status: Bluetooth, volume, network, battery, scroll for volume and middle-click mute as on the stock volume icon; an arrow for a small popup with only the app icons, shown as in the panel, with an attention dot) and a center popup (Wi-Fi, Bluetooth, power profile, night light and Do Not Disturb toggles at the top, which show a click at once; volume, up to 150% with "Raise maximum volume", and brightness sliders with their percentages in a card; a bar with the battery, opening the power page, and System Settings, started through the applet's `launchApplication`) | `plasma-workspace/0012` | Off | The stock tray items stay loaded but hidden, so the widgets in the tray keep working (global shortcuts, notification popups: Plasma's notification service only runs while the notifications widget is loaded) and their popups are the detail pages (back button returns to the center). The Wi-Fi tile's arrow opens Kinea's own Wi-Fi page in the center (`CenterWifiPage.qml`: plasma-nm's `NetworkModel` through its `AppletProxyModel`, filtered to Wi-Fi; connecting as the stock widget: saved networks activate, new PSK/WEP/SAE networks ask for the password in place, others go to `addAndActivateConnection`; scans every 10 s while shown, with a scan indicator; saved and available networks grouped; QRCA scan button; per network: connect/disconnect, share as a QR code (`CenterWifiQrCode.qml`, Prison), its settings (`Uuid=`), forgetting it, and its ConnectionDetailsModel details with right-click Copy; hidden networks and wrong-password messages through `centerwifi.cpp`, a QtDBus helper to NetworkManager exposed as the applet's `centerWifi` property); the volume slider's arrow opens Kinea's own sound page (`CenterSoundPage.qml`: plasma-pa's `SinkModel`, `SourceModel`, `SinkInputModel` and `SourceOutputModel` through `PulseObjectFilterModel` with the stock widget's filters; Devices and Applications tabs; every device with its default choice, volume, live level (`VolumeMonitor`) and the stock `ListItemMenu`; apps playing and recording with volume, level and menu; "Raise maximum volume" through the stock `GlobalConfig`); the Bluetooth tile's arrow opens Kinea's own Bluetooth page (`CenterBluetoothPage.qml`: bluedevil's `DevicesProxyModel` over its shared `SharedDevicesStateProxyModel`, so connecting progress is shared with the stock widget; sections Connected/Available; connect, disconnect, forget (`adapter.removeDevice`), Browse Files/Send File, stock's details with right-click Copy, `LaunchApp.launchWizard()` for pairing, kcm_bluetooth); the bell segment opens Kinea's own notifications popup and the Do Not Disturb tile's arrow the same view as a page of the center (`SystemCenterNotifications.qml`: a `NotificationManager.Notifications` history with the stock widget's filters and settings, grouped by app, with jobs, replies, files, swipe to close and Do Not Disturb durations; setting `lastRead` on close clears the stock widget's unread count, as the underlying `NotificationsModel` is shared); the brightness slider's and the Night Light tile's arrows open Kinea's own brightness page (`CenterBrightnessPage.qml`: powerdevil's `ScreenBrightnessControl` per display and `KeyboardBrightnessControl`, KWin's night light over D-Bus with `NightLightInhibitor`, `DarkModeControl`); the power tile's arrow opens Kinea's own power page (`CenterPowerPage.qml`: `BatteryControlModel`, `PowerProfilesControl`, `InhibitionControl`; batteries, a three-way profile selector, manual and per-app sleep blocking, kcm_powerdevilprofilesconfig and kcm_energyinfo). Of the stock popups, only the network one is still used: the wired "Networks" tile (no Wi-Fi) opens it. Each center part reads the stock widget's module (plasma-nm, BluezQt, plasma-pa, powerdevil's brightness and battery plugins, notificationmanager) through a Loader, so a missing module only hides that part. Do Not Disturb toggles through plasmashell's "toggle do not disturb" global shortcut (kglobalaccel `invokeShortcut`), so its state and on-screen display are stock. Lists scroll through Kirigami's `WheelHandler` as in Plasma's own `ScrollView` (`CenterScrolling.qml`). Strings reuse the stock widgets' translation catalogs. A widget popup opened from the center opens 50 ms after the center has closed (opened together, the closing center took the activation and the new popup closed at once) |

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
| `0011` on `0002` | Resizes the hover background |
| `0009`, `0010` on `0008` | Same file, `CompactApplet.qml` |
| `0013` on `0006` | Same delegate (`Task.qml`), icon handoff |
| `kf6-ksvg/0002` on `0001` | Same plugin (6.29 only) |

## Settings keys (`~/.config/kinearc`, `[Features]`, default `true` except T1, X1, X2, X3 and X4)

| ID | Key | Switch patch | Off = |
|---|---|---|---|
| F1 | `InstantPopups` | `plasma-desktop/0020`, `plasma-workspace/0006` | content goes into the popup at once, no fade |
| F2 | `FasterPopupClosing` | `plasma-desktop/0021` | stock QTBUG-146992 workaround (content disabled while hidden) |
| F3 | `CalendarKeepsPlace` | `plasma-workspace/0007` | calendar resets on every show/hide |
| F4 | `FewerRedraws` | `kf6-ksvg/0003` (C++, `kineasettings.cpp`) | textures loaded by image, as in stock KSvg |
| F5 | `DeferThemeCacheSaves` | `kf6-ksvg/0003` (6.29 only) | disk cache saves never held back; no such setting from KDE Frameworks 6.33 (`themeCacheOnDisk` in the app) |
| F6 | `FloatingTooltips` | `libplasma/0002` (C++, `kineasettings.cpp`) | tooltips attached to the panel |
| F10 | `SidePanelTooltips` | `libplasma/0003` (C++, `kineasettings.cpp`) | tooltips placed from Plasma's guess of the panel's position, as in stock |
| F7 | `SmoothPanelResizing` | `plasma-desktop/0019` (shell package) | window resized with the content, no spare room |
| B1 | `TaskPressShrink` | `plasma-desktop/0014` | no press shrink |
| B2 | `PanelButtonFeedback` | `plasma-desktop/0018` | no hover/press background or shrink on panel buttons |
| B3 | `TrayFeedback` | `plasma-workspace/0005` | no tray hover/press background, arrow doesn't shrink |
| B4 | `TaskStateFades` | `plasma-desktop/0015` | task frame switches at once |
| B5 | `LaunchPulse` | `plasma-desktop/0016` | stock busy indicator over starting tasks |
| M1 | `PopupSlide` | `plasma-desktop/0022`, `plasma-workspace/0008` | popups ask for KWin's stock slide again; **also turn the `kinea_popupslide` effect off** (kwinrc `[Plugins]`) |
| M3 | `TaskOpenClose` | `plasma-desktop/0017` | tasks appear/disappear at once |
| F9 | `PopupsAvoidPanels` | `plasma-desktop/0025`, `plasma-workspace/0009` | popups only kept within the screen and clear of their own panel |
| V3 | `HideOpenPopupLine` | `plasma-desktop/0028`, `plasma-workspace/0010` | the style's open-popup line (CompactApplet `expandedItem`, tray `CurrentItemHighLight`) shows |
| T1 | `RestoreOnClickedScreen` (default `false`) | `plasma-desktop/0024` | on: minimized windows come to the clicked panel's screen |
| X1 | `EditModeSidebar` (default `false`) | `plasma-desktop/0030`, `0032` (shell package) | off: the stock widget explorer dialog; on: the sidebar (turning it off closes an open sidebar) |
| X2 | `EditModePanelSettings` (default `false`) | `plasma-desktop/0031`–`0033` (shell package) | off: panel settings in Plasma's window; on: in the desktop window (turning it off closes open ones) |
| X3 | `SmoothIconSizes` (default `false`), `SmoothIconSizeFactor` (default `1.0`, 0.5–1.5) | `plasma-desktop/0034` | off: stock snapped icon sizes |
| X4 | `SystemCenter` (default `false`) | `plasma-workspace/0012` | off: the stock tray |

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
