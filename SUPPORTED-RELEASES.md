# Supported releases

Kinea is built separately for each distribution release, against that
release's exact Plasma, KDE Frameworks and Qt packages. This page lists the
releases Kinea is built for and when support is planned to end.

> These are goals, not promises. Kinea is a small project, and an update for a
> new release or a system update may not always arrive in time. When Kinea
> doesn't match the installed Plasma or Qt, the Kinea session runs as stock
> Plasma until a matching Kinea update arrives, and the normal Plasma session
> is never affected.

## Releases

| Distribution | Release | Plasma | Status | Support planned until |
|---|---|---|---|---|
| Kubuntu | 26.10 | 6.7.5 | Supported | July 2027 |
| Kubuntu | 27.04 | - | Planned | - |
| Fedora | 45 | 6.8.4 | Supported | December 2027 |

Statuses:

- **Supported:** new Kinea versions are built for this release.
- **Updates only:** no new features, but Kinea is rebuilt when a system update
  (for example a Plasma bugfix release or a Qt security update) would
  otherwise pause it.
- **Ended:** no more builds. Kinea keeps working until the next system update
  that changes Plasma, KDE Frameworks or Qt.

## Goals

### Kubuntu interim releases

- Supported for about 9 months, until around the end of Ubuntu's own support
  for the release.
- New features go to the newest release. Older releases that are still
  supported get rebuilds when a system update would pause Kinea, such as a
  Plasma bugfix release or a Qt security update.
- Fixes are not backported to older releases by default; the patches are
  public, so anyone can backport them.

### Kubuntu LTS releases

- Supported from Kubuntu 28.04 LTS onwards.
- Supported for about 3 years, like Kubuntu's own LTS support, until shortly
  after the first point release of the next Kubuntu LTS (when Ubuntu starts
  offering the upgrade).
- LTS releases mostly receive Plasma bugfix releases, so most updates are
  rebuilds.

### Fedora releases

- Supported until around the end of Fedora's own support for the release
  (about 13 months, until four weeks after the release two versions later).
- Fedora updates Plasma, KDE Frameworks and Qt during a release, including
  new Plasma feature versions, so the Kinea session pauses more often than
  on Kubuntu. Kinea is rebuilt for these updates; until a rebuild arrives,
  the Kinea session runs as stock Plasma.
- New features go to every supported Fedora release.

## After a distribution upgrade

On Kubuntu, Ubuntu's release upgrader turns off third-party repositories,
including Eggnos Apps. After upgrading and restarting, turn the Eggnos Apps
repository back on to get Kinea's build for the new release (see
[Updates and removing apps](https://docs.eggnos.org/book/installing-eggnos-apps/page/updates-and-removing-apps)).
Until then, the Kinea session runs as stock Plasma, since the new release
ships different Plasma and Qt versions.

## When support ends

Packages for a release whose support has ended may be removed from Eggnos
Apps some time later. Installed copies keep working as described above. The
packages for every release stay available on the project's
[GitHub releases](../../releases) page.
