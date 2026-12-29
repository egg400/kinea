/*
    SPDX-FileCopyrightText: 2026 Kinea contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include <QObject>
#include <QVariant>
#include <qqmlregistration.h>

/*
 * What the Kinea app reads and writes:
 * - ~/.config/kinearc, group [Features]: the patched Plasma's switches,
 *   written with KConfig::Notify so plasmashell applies them at once;
 *   group [General]: the app's own state (FirstRunDone); group [Theme]:
 *   PreviousStyle, the Plasma Style in use before Kinea's was applied.
 * - ~/.config/plasmarc, group [Theme] name: the Plasma Style, changed with
 *   plasma-apply-desktoptheme.
 * - ~/.config/kwinrc, group [Effect-<id>]: options of Kinea's KWin effects,
 *   followed by a reconfigure of that effect over D-Bus; group [Plugins]:
 *   <id>Enabled, followed by loading or unloading the effect.
 * Settings that are back at their default are deleted rather than written.
 */
class KineaBackend : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Backend)
    QML_SINGLETON

    // Bumped after every write, so QML bindings that read settings re-read.
    Q_PROPERTY(int revision READ revision NOTIFY revisionChanged)
    // The session the app runs in: the Kinea session, and whether its
    // overlay is on (off after a version mismatch, see startkinea).
    Q_PROPERTY(bool kineaSession READ kineaSession CONSTANT)
    Q_PROPERTY(bool overlayActive READ overlayActive CONSTANT)
    Q_PROPERTY(QString overlayOffReason READ overlayOffReason CONSTANT)
    Q_PROPERTY(bool firstRunDone READ firstRunDone NOTIFY revisionChanged)
    Q_PROPERTY(QString version READ version CONSTANT)
    // The version of the installed package if it differs, else empty: a
    // package also holds older builds of Kinea, each with its own app.
    Q_PROPERTY(QString otherPackageVersion READ otherPackageVersion CONSTANT)
    // Whether KSvg saves its theme cache to disk (up to KDE Frameworks 6.32).
    Q_PROPERTY(bool themeCacheOnDisk READ themeCacheOnDisk CONSTANT)
    // The Plasma Style in use (plasmarc), and the one to go back to.
    Q_PROPERTY(QString plasmaStyle READ plasmaStyle NOTIFY revisionChanged)
    Q_PROPERTY(QString previousStyle READ previousStyle NOTIFY revisionChanged)
    // "Kinea-Dark" or "Kinea-Light", whichever matches the colour scheme.
    Q_PROPERTY(QString matchingKineaStyle READ matchingKineaStyle NOTIFY revisionChanged)

public:
    explicit KineaBackend(QObject *parent = nullptr);

    int revision() const;
    bool kineaSession() const;
    bool overlayActive() const;
    QString overlayOffReason() const;
    bool firstRunDone() const;
    QString version() const;
    QString otherPackageVersion() const;
    bool themeCacheOnDisk() const;
    QString plasmaStyle() const;
    QString previousStyle() const;
    QString matchingKineaStyle() const;

    // kinearc [Features] <key>, default true.
    Q_INVOKABLE bool feature(const QString &key, bool defaultValue = true) const;
    Q_INVOKABLE void setFeature(const QString &key, bool value, bool defaultValue = true);
    // kinearc [Features] <key>: an option of a feature (e.g. a size factor).
    Q_INVOKABLE QVariant featureOption(const QString &key, const QVariant &defaultValue) const;
    Q_INVOKABLE void setFeatureOption(const QString &key, const QVariant &value, const QVariant &defaultValue);

    // kwinrc [Effect-<effect>] <key>.
    Q_INVOKABLE QVariant effectOption(const QString &effect, const QString &key, const QVariant &defaultValue) const;
    Q_INVOKABLE void setEffectOption(const QString &effect, const QString &key, const QVariant &value, const QVariant &defaultValue);

    // kwinrc [Plugins] <effect>Enabled, and load/unload it in the running KWin.
    Q_INVOKABLE bool effectEnabled(const QString &effect, bool defaultValue) const;
    Q_INVOKABLE void setEffectEnabled(const QString &effect, bool enabled, bool defaultValue);

    Q_INVOKABLE void setFirstRunDone();

    // Plasma Styles: whether one is installed, its display name, applying
    // one (remembering the non-Kinea style it replaces), and going back.
    Q_INVOKABLE bool styleInstalled(const QString &id) const;
    Q_INVOKABLE QString styleName(const QString &id) const;
    Q_INVOKABLE bool isKineaStyle(const QString &id) const;
    Q_INVOKABLE void applyStyle(const QString &id);
    Q_INVOKABLE void restorePreviousStyle();

    // System Settings' Animations page, with the animation speed.
    Q_INVOKABLE void openAnimationSettings();

    // Plasma's log out prompt (Kinea's changes load at the next login).
    Q_INVOKABLE void promptLogout();

    // Copies what a bug report needs to the clipboard: versions, distro,
    // session state, plus the given settings text; returns the whole text.
    Q_INVOKABLE QString copyBugReportInfo(const QString &settings);

Q_SIGNALS:
    void revisionChanged();

private:
    void changed();
    void callKWin(const QString &method, const QString &effect);
    void runApplyStyle(const QString &id);

    int m_revision = 0;
};
