/*
    SPDX-FileCopyrightText: 2026 Kinea contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include <KConfigWatcher>
#include <KSharedConfig>

#include <QQmlEngine>
#include <QQmlPropertyMap>

/*
 * Kinea's runtime settings, for the patched Plasma QML:
 *
 *     import org.eggnos.kinea as Kinea
 *     ... Kinea.Settings.taskPressShrink ...
 *
 * Every feature is a property (a QQmlPropertyMap, so bindings follow changes).
 * Values come from ~/.config/kinearc, group [Features]: key = the property name
 * with its first letter upper case (taskPressShrink -> TaskPressShrink). A key
 * that is not set has its built-in default (features[] in settings.cpp);
 * KConfig's cascade also reads /etc/xdg/kinearc, so a distro or admin can
 * change defaults there.
 *
 * Changes apply at once when they are written with notify (KConfig::Notify,
 * `kwriteconfig6 --notify`), as the Kinea app does; others on the next
 * plasmashell start. Properties are read-only for QML.
 */
class KineaSettings : public QQmlPropertyMap
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Settings)
    QML_SINGLETON

public:
    explicit KineaSettings(QObject *parent = nullptr);

    static KineaSettings *create(QQmlEngine *engine, QJSEngine *);

protected:
    QVariant updateValue(const QString &key, const QVariant &input) override;

private:
    void load();

    KSharedConfigPtr m_config;
    KConfigWatcher::Ptr m_watcher;
};
