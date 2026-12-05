# Contributing to Kinea

Thanks for helping. Bug reports, ideas and pull requests are all welcome.

## Issues

- **Bugs:** use the bug report form. Paste the output of the Kinea app's
  **Problems → Copy details for a bug report** button, and say whether the
  problem also happens with the setting turned off and in the normal Plasma
  session.
- **Ideas:** use the feature request form. Kinea stays close to stock Plasma:
  changes that make Plasma feel more responsive, move more smoothly or fix a
  bug fit best. Large redesigns of Plasma's look or layout usually don't.

## Principles

These keep Kinea safe to install and easy to update to each new Plasma
version:

- **Never replace stock packages.** Everything Kinea changes is installed in
  the overlay (`/opt/kinea`, plus new files such as the session and the
  Plasma Styles) and only loaded in the Kinea session.
- **Small patches.** Each patch does one thing and touches as little of
  Plasma as it can, so it rebases cleanly onto the next Plasma version.
- **Every change has a switch.** New behaviour reads a key in
  `kinearc [Features]` (through the `org.eggnos.kinea` QML module or the
  C++ helpers in the patched plugins) and does exactly what stock Plasma does
  when it's off. Add the setting to `src/kinea-app/qml/catalog.js` and
  `docs/patch-map.md`.
- **Respect the animation speed.** Animations scale with Plasma's global
  animation speed, and "Instant" turns them off.
- **KWin is not patched.** Window motion is done with KWin script effects
  shipped in the overlay.
- **Comments describe the code as it is**, for the next developer: what it
  does and why, not its history.

## Working on patches

The build runs in a Kubuntu container matching the target release (currently
26.10, named `kinea-build` by default; set `KINEA_BUILD_CONTAINER` to use
another). For each patched source package, `build/src/<package>` is a git
repository whose first commit is the distribution's source and whose further
commits are the patch series from `patches/<package>`.

1. Commit your change in the source repository under `build/src/`.
2. Export the series again, for example:
   `git -C build/src/plasma-desktop-6.7.5 format-patch -q -o ../../../patches/plasma-desktop <first-commit>`
3. Build everything and the package with `bash scripts/build-all.sh`
   (bump `packaging/revision` and add a `packaging/changelog` entry first).

Setting up the container and the source trees from scratch is not scripted
yet; a setup script is planned.

## Testing

Test in a virtual machine or on a system you can roll back (for example a
Btrfs snapshot), and keep a way back: the normal Plasma session or a text
console. Check the change with its setting on and off, and with the
animation speed set to "Instant".

## Using AI

Kinea itself was written with the help of AI, and its commits say so
(`Co-Authored-By` lines). Contributions written fully or partly with AI or
LLM tools are welcome on the same terms:

- **Say so.** State in the pull request that AI was used and to what
  extent: for example, all of the code, parts of it, or only reviewing or
  writing the description. Commit trailers such as `Co-Authored-By` are
  welcome too.
- **You are responsible for the result.** The quality of AI-written code
  depends on the person guiding it. Test the change properly, look for bugs
  yourself, and get them fixed the right way: find the cause instead of
  adding a workaround that hides it.
- **Same bar as any other change.** A pull request that follows these
  guidelines and is genuinely useful will be accepted, however it was
  written.

## Pull requests

- One change per pull request, with its patch(es), its setting, and an
  updated `docs/patch-map.md`.
- Describe what changes for the user and how you tested it.
- Say whether and how AI was used (see above).
- Patches to KSvg and libplasma are LGPL-2.0-or-later, everything else
  GPL-2.0-or-later. By contributing you agree to license your work that way.
