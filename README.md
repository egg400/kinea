# Kinea

An add-on for KDE Plasma. It isn't a theme: it patches Plasma's own code and
runs in its own login session, next to your normal Plasma.

## What it fixes

- **Popups make you wait.** A widget's popup only appears once its content is
  ready, and closing one can freeze Plasma for a moment (about 0.3 s for the
  clock's calendar). With Kinea, the popup's frame appears the moment you
  click and closes without the freeze.
- **Clicks give no feedback.** Panel buttons like the app menu and the clock,
  and tray icons, don't react to hover or press. Kinea highlights them on
  hover and shrinks them slightly while pressed, as it does for task icons.
- **Things change in a single frame.** Apps pop into the task manager, task
  backgrounds switch at once, and panels that fit their content jump to
  their new length. Kinea slides, fades and resizes them gradually.
- **Popups and tooltips land in the wrong place.** Popups can cover your
  other panels, tooltips on a floating panel stick to the screen edge, and
  tooltips on a side panel sit next to the wrong spot. With a task manager
  on each screen, windows don't always minimize into their icon.
- **Animations stutter.** Plasma redraws frames it already drew, and on
  Kubuntu 26.10 it can save its cache in the middle of an animation.

Every change can be switched off in the Kinea app. The "Bugfixes and
optimizations only" preset leaves Plasma's look and motion exactly as stock.

> Kinea is an independent project. It is not made, endorsed or supported by
> KDE e.V. or the KDE community. Please don't report problems you see in the
> Kinea session to KDE unless they also happen in the normal Plasma session.

## How it works

- **Its own session.** Kinea installs next to Plasma and never replaces your
  distribution's Plasma packages. Its patched plugins live in `/opt/kinea`
  and are only loaded in the **Plasma (Kinea)** session. The normal Plasma
  session stays stock: to go back, choose "Plasma" on the login screen.
  Both sessions use the same panels, widgets and settings, so a change made
  in one shows up in the other. That includes the Plasma Style: a Kinea
  style picked in the first-run guide becomes the normal session's style
  too. Kinea's own switches and animation options only affect the Kinea
  session.
- **Built for exact Plasma versions.** The patched parts use Plasma's and
  Qt's private interfaces, so each build of Kinea matches exact package
  versions. A Kinea package can hold builds for several versions: a new one,
  and older ones from the previous release. At every login, the Kinea session
  loads the one that fits. If none does, because your distribution updated
  Plasma before Kinea, the session runs as stock Plasma until a matching
  Kinea update arrives. That happens least on distributions that keep one Plasma
  version for a whole release, such as Kubuntu. It can happen more often on
  Fedora, which updates Plasma, Qt and KDE Frameworks during a release, and
  most often on rolling distributions.
- **Settings apply live.** The Kinea app writes `~/.config/kinearc` and
  KWin's effect options; the patched code follows them without a restart.

## Supported systems

Kubuntu 26.10 (Plasma 6.7.5) and Fedora 45 (Plasma 6.8.4), Wayland only. See
[SUPPORTED-RELEASES.md](SUPPORTED-RELEASES.md) for every release Kinea is
built for, how long each is supported, and what happens after a
distribution upgrade.

## Installing

Kinea is distributed through [Eggnos Apps](https://apps.eggnos.org). See
the [Kinea documentation](https://docs.eggnos.org/book/kinea) for installing,
the settings, and fixing problems.

## Reporting problems

1. Turn off the Kinea settings that have to do with the problem, or choose
   the "Nothing" preset. If the problem goes away, Kinea causes it.
2. Try the normal Plasma session. If it happens there too, it's a Plasma bug;
   you can report it to [KDE](https://bugs.kde.org) as well.
3. [Open an issue](../../issues/new/choose). The Kinea app's
   **Problems → Copy details for a bug report** button copies the versions
   and settings an issue needs.

Problems that turn out to be Plasma bugs are welcome here too.

## Repository layout

| Path | What it is |
|---|---|
| `patches/` | Patch series per KDE source package and version (`patches/<package>/<series>/`, `git format-patch`), applied to the distribution's source |
| `kwin-effects/` | KWin script effects: copies of KWin's effects per KWin version, and Kinea's own (`shared/`) |
| `targets/` | One folder per distribution release: its settings, the source versions and series it uses, the package versions it's made for (`stamp`, `parts`), and the last published package |
| `overlay/` | Files installed as they are: the session, `startkinea`, `kinea-build` (picks the build that fits), the Kinea Plasma Styles |
| `src/kinea-app/` | The Kinea app (settings, presets, first-run guide); Qt Quick with Kirigami |
| `src/kinea-qml/` | The `org.eggnos.kinea` QML module the patched QML reads its settings from |
| `packaging/` | Package metadata, version and changelog |
| `scripts/` | Build scripts (run in a build container per target) |
| `docs/patch-map.md` | Every setting and the patches behind it |

The developer documentation (how the session starts, the runtime settings, a
reference of every patch) is in the
[For developers](https://docs.eggnos.org/book/kinea) chapter of the docs.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

Kinea's own code, the patches to Plasma and the modified KWin effects are
licensed under the GNU General Public License, version 2 or later
([LICENSE](LICENSE)). The patches to KSvg and libplasma and the Kinea Plasma
Styles (based on Breeze) are licensed under the GNU Library General Public
License, version 2 or later
([LICENSES/LGPL-2.0-or-later.txt](LICENSES/LGPL-2.0-or-later.txt)), like the
code they change.

KDE® and the K Desktop Environment® logo are registered trademarks of KDE e.V.
