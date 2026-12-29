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

## Building

Kinea is built separately for each distribution release, a *target* with its
own folder in `targets/` (for example `kubuntu-26.10`). The build runs in a
rootless podman container with that release, so no build dependencies end up
on your system. You need podman and git.

1. Set everything up once per target (downloads about 1 GB into the
   container): `sh scripts/setup-build.sh kubuntu-26.10`
2. Build the plugins, the app and the package:
   `sh scripts/build-all.sh kubuntu-26.10`
   The package ends up in `build/kubuntu-26.10/deb/` (for an RPM target such
   as `fedora-45`, in `build/fedora-45/rpm/`).

`scripts/setup-build.sh` creates the container (`kinea-build-<target>`; set
`KINEA_BUILD_CONTAINER` to use another name) and, for every source package in
`targets/<target>/sources`, unpacks that exact version, with the
distribution's own patches, into `build/<target>/src/<package>-<version>/`: a
git repository whose first commit is the distribution's source and whose
further commits are the series from `patches/<package>/<series>/`, configured
like the distribution's package. Running it again skips what is done already.
If `sources` names another revision of the same version (for example a rebuild
by the distribution), it moves the old source tree aside and makes a new one.
Everything lives in the container and in `build/<target>/`; removing both
removes it all.

A target's folder holds `target.conf` (package format, container image, file
locations, the KWin version and the stock packages the overlay copies from),
`sources` (each source package's version and patch series), `stamp` (the
package versions the build is made for, which the version guard checks),
`parts` (which of those packages each part of the build needs) and
`published` (see
[Builds for several Plasma versions](#builds-for-several-plasma-versions)).

## Working on patches

1. Commit your change in the source tree under `build/<target>/src/`.
2. Export the series again, for example:
   `git -C build/kubuntu-26.10/src/plasma-desktop-6.7.5 format-patch -q -o "$PWD/patches/plasma-desktop/6.7" <first-commit>`
3. Build with `sh scripts/build-all.sh <target>` (bump `packaging/revision`
   and add a `packaging/changelog` entry first).

Every series of a package has the same patches under the same numbers, so a
change usually goes into each series (for example `plasma-desktop/6.7` and
`6.8`); port it to the others in their targets' source trees. A patch that a
newer version no longer needs is left out of that series, and its number stays
unused there.

For a new Plasma version, update the versions in the target's `sources` and
`stamp` (for a new major version also the series: copy the newest one to start
from). If the stamp names other packages than before, `parts` has to name them
as well. Then run `scripts/setup-build.sh <target>` to unpack the new sources
next to the old ones; it applies the series there. If a patch no longer
applies, it stops in the middle of `git am` in that tree: fix the patch there,
`git am --continue`, export the series and run the setup again.

This also works while a Fedora update is still in testing: the script takes
the packages from Fedora's test repository or its build server, and updates
the ones in the build container to the versions in the stamp.

## Builds for several Plasma versions

A package holds a new build and up to two older ones, so that a Kinea update
can come out before the distribution's Plasma update and works before and
after it. Each build is a folder in `/opt/kinea/builds/` with its own `stamp`,
its parts (named after the source packages) and its own copy of the app.

At login, `/opt/kinea/bin/kinea-build` picks the newest build whose stamp fits
completely. While a distribution hands out an update gradually, as Ubuntu
does, a computer can have some packages in the old and some in the new
version. Then every part comes from the newest build that fits it, as long as
all these builds were made from the same code. If that isn't possible either,
the session runs as stock Plasma.

Only the new build is compiled. The older ones are taken unchanged from the
last published package, which `targets/<target>/published` names.
`scripts/older-builds.sh` looks for that file in `build/<target>/`, downloads
it from the project's GitHub releases if it isn't there, and checks its
SHA-256. Set `KINEA_OLDER_BUILDS=no` for a package without older builds.

For releases, this means:

- After publishing a release, put its file names and SHA-256 into the
  `published` files.
- A release that adds a build for a coming Plasma version brings no other
  changes. The older builds stay as they are, so a change would only reach
  the people who already have the new Plasma, and Kinea would pause on
  computers that are in the middle of a gradual update.
- If a fix has to go into both, build it for the older version first and name
  that package in `published` while building for the newer one.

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
