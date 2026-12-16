/*
    SPDX-FileCopyrightText: 2026 Kinea contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "settings.h"

#include <KConfigGroup>

#include <QLoggingCategory>

#include <algorithm>

Q_LOGGING_CATEGORY(KINEA_SETTINGS, "org.eggnos.kinea.settings", QtInfoMsg)

namespace
{
const QString s_fileName = QStringLiteral("kinearc");
const QString s_group = QStringLiteral("Features");

struct Feature {
    const char *name; // property name; the config key is the same with an upper-case first letter
    bool defaultValue;
};

// One entry per switchable feature (see docs/patch-map.md for what each one is).
constexpr Feature features[] = {
    // Fixes and performance
    {"instantPopups", true}, // F1: popup frame first, content fades in (panel and tray popups)
    {"fasterPopupClosing", true}, // F2: hidden popups drop their transient parent instead of disabling content
    {"calendarKeepsPlace", true}, // F3: the clock's calendar resets only when it moved
    {"smoothPanelResizing", true}, // F7: fit-content panels resize their window rarely
    {"minimizeTargets", true}, // F8: task managers keep KWin's minimize targets up to date (Wayland)
    {"popupsAvoidPanels", true}, // F9: applet popups stay clear of every panel, not just their own
    // Feedback
    {"taskPressShrink", true}, // B1: task icons shrink while pressed
    {"panelButtonFeedback", true}, // B2: panel buttons get hover/press backgrounds and shrink
    {"trayFeedback", true}, // B3: tray icons get hover backgrounds, the arrow shrinks
    {"taskStateFades", true}, // B4: task frames fade between states
    {"launchPulse", true}, // B5: starting tasks pulse instead of a busy indicator
    // Motion
    {"popupSlide", true}, // M1: applet popups ask for no KWin slide (the kinea_popupslide effect slides them)
    {"taskOpenClose", true}, // M3: unpinned tasks open/close animated
    // Visual tweaks
    {"hideOpenPopupLine", true}, // V3: no style line under a button whose popup is open (its feedback background shows it)
    // Behaviour (off by default)
    {"restoreOnClickedScreen", false}, // T1: restoring a minimized window from a task manager brings it to that panel's screen (Wayland)
    // Experimental (off by default)
    {"editModeSidebar", false}, // X1: the widget explorer is a sidebar in the desktop window
    {"editModePanelSettings", false}, // X2: panel settings show in the desktop window
    {"smoothIconSizes", false}, // X3: task icons follow the panel's size continuously
    {"systemCenter", false}, // X4: the system tray shows the system center (segments, center popup, app icons popup)
};

struct Number {
    const char *name; // property name; the config key is the same with an upper-case first letter
    double defaultValue;
    double min;
    double max;
};

// Numeric options of features.
constexpr Number numbers[] = {
    {"smoothIconSizeFactor", 1.0, 0.5, 1.5}, // X3: task icon size relative to its box
};

QString configKey(const char *name)
{
    QString key = QString::fromLatin1(name);
    key[0] = key[0].toUpper();
    return key;
}
}

KineaSettings::KineaSettings(QObject *parent)
    : QQmlPropertyMap(this, parent)
    , m_config(KSharedConfig::openConfig(s_fileName, KConfig::NoGlobals))
{
    load();

    m_watcher = KConfigWatcher::create(m_config);
    connect(m_watcher.data(), &KConfigWatcher::configChanged, this, [this](const KConfigGroup &group) {
        if (group.name() == s_group) {
            load();
        }
    });
}

KineaSettings *KineaSettings::create(QQmlEngine *engine, QJSEngine *)
{
    // One instance per engine (plasmashell has one); the engine owns it.
    return new KineaSettings(engine);
}

void KineaSettings::load()
{
    m_config->reparseConfiguration();
    const KConfigGroup group = m_config->group(s_group);
    for (const Feature &feature : features) {
        const QString name = QString::fromLatin1(feature.name);
        const bool value = group.readEntry(configKey(feature.name), feature.defaultValue);
        if (!contains(name) || this->value(name).toBool() != value) {
            insert(name, value);
            qCDebug(KINEA_SETTINGS) << name << "=" << value;
        }
    }
    for (const Number &number : numbers) {
        const QString name = QString::fromLatin1(number.name);
        const double value = std::clamp(group.readEntry(configKey(number.name), number.defaultValue), number.min, number.max);
        if (!contains(name) || this->value(name).toDouble() != value) {
            insert(name, value);
            qCDebug(KINEA_SETTINGS) << name << "=" << value;
        }
    }
}

QVariant KineaSettings::updateValue(const QString &key, const QVariant &)
{
    // Read-only for QML: keep the current value.
    return value(key);
}
