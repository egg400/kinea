/*
    SPDX-FileCopyrightText: 2026 Kinea contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "backend.h"

#include <KConfigGroup>
#include <KCoreAddons>
#include <KOSRelease>
#include <KPluginMetaData>
#include <KSharedConfig>
#include <kcoreaddons_version.h>

#include <QClipboard>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QGuiApplication>
#include <QLoggingCategory>
#include <QProcess>
#include <QStandardPaths>

Q_LOGGING_CATEGORY(KINEA_APP, "org.eggnos.kinea.app", QtInfoMsg)

namespace
{
KSharedConfigPtr kineaConfig()
{
    return KSharedConfig::openConfig(QStringLiteral("kinearc"), KConfig::NoGlobals);
}

KSharedConfigPtr kwinConfig()
{
    return KSharedConfig::openConfig(QStringLiteral("kwinrc"), KConfig::NoGlobals);
}

KSharedConfigPtr plasmaConfig()
{
    return KSharedConfig::openConfig(QStringLiteral("plasmarc"), KConfig::NoGlobals);
}

QString styleMetadataPath(const QString &id)
{
    return QStandardPaths::locate(QStandardPaths::GenericDataLocation,
                                  QStringLiteral("plasma/desktoptheme/") + id + QStringLiteral("/metadata.json"));
}

QString effectGroup(const QString &effect)
{
    return QStringLiteral("Effect-") + effect;
}
}

KineaBackend::KineaBackend(QObject *parent)
    : QObject(parent)
{
}

int KineaBackend::revision() const
{
    return m_revision;
}

bool KineaBackend::kineaSession() const
{
    return qEnvironmentVariable("KINEA_SESSION") == QLatin1String("1");
}

bool KineaBackend::overlayActive() const
{
    return qEnvironmentVariable("KINEA_OVERLAY") == QLatin1String("on");
}

QString KineaBackend::overlayOffReason() const
{
    return qEnvironmentVariable("KINEA_GUARD_REASON");
}

bool KineaBackend::firstRunDone() const
{
    return kineaConfig()->group(QStringLiteral("General")).readEntry("FirstRunDone", false);
}

QString KineaBackend::version() const
{
    return QStringLiteral(KINEA_PACKAGE_VERSION);
}

QString KineaBackend::otherPackageVersion() const
{
    // Set by /opt/kinea/bin/kinea, which starts the app.
    const QString package = qEnvironmentVariable("KINEA_PACKAGE");
    return package == version() ? QString() : package;
}

bool KineaBackend::themeCacheOnDisk() const
{
    // The Frameworks are released together, and Kinea only runs on the versions
    // it was built for: KCoreAddons' version at build time is KSvg's.
    return KCOREADDONS_VERSION < QT_VERSION_CHECK(6, 33, 0);
}

QString KineaBackend::plasmaStyle() const
{
    auto config = plasmaConfig();
    config->reparseConfiguration();
    return config->group(QStringLiteral("Theme")).readEntry("name", QStringLiteral("default"));
}

QString KineaBackend::previousStyle() const
{
    return kineaConfig()->group(QStringLiteral("Theme")).readEntry("PreviousStyle", QString());
}

QString KineaBackend::matchingKineaStyle() const
{
    // The window background of the colour scheme ("r,g,b"); no entry means
    // Breeze Light, Plasma's default.
    auto globals = KSharedConfig::openConfig(QStringLiteral("kdeglobals"), KConfig::NoGlobals);
    globals->reparseConfiguration();
    const QStringList rgb = globals->group(QStringLiteral("Colors:Window")).readEntry("BackgroundNormal", QString()).split(QLatin1Char(','));
    bool dark = false;
    if (rgb.size() >= 3) {
        const double luma = 0.299 * rgb[0].toInt() + 0.587 * rgb[1].toInt() + 0.114 * rgb[2].toInt();
        dark = luma < 128;
    }
    return dark ? QStringLiteral("Kinea-Dark") : QStringLiteral("Kinea-Light");
}

bool KineaBackend::styleInstalled(const QString &id) const
{
    return id == QLatin1String("default") || !styleMetadataPath(id).isEmpty();
}

QString KineaBackend::styleName(const QString &id) const
{
    const QString path = styleMetadataPath(id);
    if (!path.isEmpty()) {
        const QString name = KPluginMetaData::fromJsonFile(path).name();
        if (!name.isEmpty()) {
            return name;
        }
    }
    return id == QLatin1String("default") ? QStringLiteral("Breeze") : id;
}

bool KineaBackend::isKineaStyle(const QString &id) const
{
    return id.startsWith(QLatin1String("Kinea-"));
}

void KineaBackend::applyStyle(const QString &id)
{
    if (!styleInstalled(id) || id == plasmaStyle()) {
        return;
    }
    const QString current = plasmaStyle();
    if (isKineaStyle(id) && !isKineaStyle(current)) {
        auto config = kineaConfig();
        config->group(QStringLiteral("Theme")).writeEntry("PreviousStyle", current);
        config->sync();
    }
    runApplyStyle(id);
}

void KineaBackend::restorePreviousStyle()
{
    QString previous = previousStyle();
    if (previous.isEmpty() || !styleInstalled(previous)) {
        previous = QStringLiteral("default");
    }
    auto config = kineaConfig();
    config->group(QStringLiteral("Theme")).deleteEntry("PreviousStyle");
    config->sync();
    runApplyStyle(previous);
}

void KineaBackend::runApplyStyle(const QString &id)
{
    // plasma-apply-desktoptheme writes plasmarc and tells the running
    // Plasma, which switches at once.
    auto *process = new QProcess(this);
    connect(process, &QProcess::finished, this, [this, process, id](int exitCode) {
        qCInfo(KINEA_APP) << "plasma-apply-desktoptheme" << id << "exit" << exitCode << process->readAll().trimmed();
        process->deleteLater();
        changed();
    });
    process->setProcessChannelMode(QProcess::MergedChannels);
    process->start(QStringLiteral("plasma-apply-desktoptheme"), {id});
    changed();
}

bool KineaBackend::feature(const QString &key, bool defaultValue) const
{
    return kineaConfig()->group(QStringLiteral("Features")).readEntry(key, defaultValue);
}

void KineaBackend::setFeature(const QString &key, bool value, bool defaultValue)
{
    auto config = kineaConfig();
    KConfigGroup group = config->group(QStringLiteral("Features"));
    if (value == defaultValue) {
        group.deleteEntry(key, KConfig::Notify);
    } else {
        group.writeEntry(key, value, KConfig::Notify);
    }
    config->sync();
    qCDebug(KINEA_APP) << "kinearc" << key << "=" << value;
    changed();
}

QVariant KineaBackend::featureOption(const QString &key, const QVariant &defaultValue) const
{
    const KConfigGroup group = kineaConfig()->group(QStringLiteral("Features"));
    // QML passes whole numbers (a default of 1.0) as int, and KConfig reads
    // an entry as the default's type: "0.95" would fail and give the
    // default. Numbers are read as double.
    switch (defaultValue.typeId()) {
    case QMetaType::Int:
    case QMetaType::UInt:
    case QMetaType::LongLong:
    case QMetaType::ULongLong:
    case QMetaType::Double:
    case QMetaType::Float:
        return group.readEntry(key, defaultValue.toDouble());
    default:
        return group.readEntry(key, defaultValue);
    }
}

void KineaBackend::setFeatureOption(const QString &key, const QVariant &value, const QVariant &defaultValue)
{
    auto config = kineaConfig();
    KConfigGroup group = config->group(QStringLiteral("Features"));
    if (value == defaultValue || value.toString() == defaultValue.toString()) {
        group.deleteEntry(key, KConfig::Notify);
    } else {
        group.writeEntry(key, value, KConfig::Notify);
    }
    config->sync();
    qCDebug(KINEA_APP) << "kinearc" << key << "=" << value;
    changed();
}

QVariant KineaBackend::effectOption(const QString &effect, const QString &key, const QVariant &defaultValue) const
{
    return kwinConfig()->group(effectGroup(effect)).readEntry(key, defaultValue);
}

void KineaBackend::setEffectOption(const QString &effect, const QString &key, const QVariant &value, const QVariant &defaultValue)
{
    auto config = kwinConfig();
    KConfigGroup group = config->group(effectGroup(effect));
    if (value == defaultValue || value.toString() == defaultValue.toString()) {
        group.deleteEntry(key, KConfig::Notify);
    } else {
        group.writeEntry(key, value, KConfig::Notify);
    }
    config->sync();
    qCDebug(KINEA_APP) << "kwinrc" << effect << key << "=" << value;
    callKWin(QStringLiteral("reconfigureEffect"), effect);
    changed();
}

bool KineaBackend::effectEnabled(const QString &effect, bool defaultValue) const
{
    return kwinConfig()->group(QStringLiteral("Plugins")).readEntry(effect + QStringLiteral("Enabled"), defaultValue);
}

void KineaBackend::setEffectEnabled(const QString &effect, bool enabled, bool defaultValue)
{
    auto config = kwinConfig();
    KConfigGroup group = config->group(QStringLiteral("Plugins"));
    const QString key = effect + QStringLiteral("Enabled");
    if (enabled == defaultValue) {
        group.deleteEntry(key, KConfig::Notify);
    } else {
        group.writeEntry(key, enabled, KConfig::Notify);
    }
    config->sync();
    qCDebug(KINEA_APP) << "kwinrc Plugins" << key << "=" << enabled;
    callKWin(enabled ? QStringLiteral("loadEffect") : QStringLiteral("unloadEffect"), effect);
    changed();
}

void KineaBackend::setFirstRunDone()
{
    auto config = kineaConfig();
    config->group(QStringLiteral("General")).writeEntry("FirstRunDone", true);
    config->sync();
    changed();
}

void KineaBackend::openAnimationSettings()
{
    QProcess::startDetached(QStringLiteral("systemsettings"), {QStringLiteral("kcm_animations")});
}

void KineaBackend::promptLogout()
{
    QDBusMessage message = QDBusMessage::createMethodCall(QStringLiteral("org.kde.LogoutPrompt"),
                                                          QStringLiteral("/LogoutPrompt"),
                                                          QStringLiteral("org.kde.LogoutPrompt"),
                                                          QStringLiteral("promptLogout"));
    QDBusConnection::sessionBus().asyncCall(message);
}

QString KineaBackend::copyBugReportInfo(const QString &settings)
{
    // plasmashell prints "plasmashell <version>".
    QString plasma;
    QProcess process;
    process.start(QStringLiteral("plasmashell"), {QStringLiteral("--version")});
    if (process.waitForFinished(3000)) {
        plasma = QString::fromUtf8(process.readAllStandardOutput()).trimmed().section(QLatin1Char(' '), -1);
    }

    QString session;
    if (!kineaSession()) {
        session = QStringLiteral("normal Plasma session");
    } else if (overlayActive()) {
        // The build in use, or the build of each part (see startkinea).
        session = QStringLiteral("Kinea session, Kinea active (build %1)").arg(qEnvironmentVariable("KINEA_BUILD", QStringLiteral("unknown")));
    } else {
        session = QStringLiteral("Kinea session, Kinea paused");
        if (!overlayOffReason().isEmpty()) {
            session += QStringLiteral(" (") + overlayOffReason() + QLatin1Char(')');
        }
    }

    const QString text = QStringLiteral("Kinea: %1\nPlasma: %2\nFrameworks: %3\nQt: %4\nDistribution: %5\nGraphics platform: %6\nSession: %7\nPlasma Style: %8\n%9")
                             .arg(otherPackageVersion().isEmpty() ? version() : version() + QStringLiteral(" (package %1)").arg(otherPackageVersion()),
                                  plasma.isEmpty() ? QStringLiteral("unknown") : plasma,
                                  KCoreAddons::versionString(),
                                  QString::fromLatin1(qVersion()),
                                  KOSRelease().prettyName(),
                                  QGuiApplication::platformName(),
                                  session,
                                  plasmaStyle(),
                                  settings);
    QGuiApplication::clipboard()->setText(text);
    return text;
}

void KineaBackend::changed()
{
    ++m_revision;
    Q_EMIT revisionChanged();
}

void KineaBackend::callKWin(const QString &method, const QString &effect)
{
    // Fire and forget: without a running KWin (e.g. in a test) nothing happens,
    // and the setting still applies at the next login.
    QDBusMessage message =
        QDBusMessage::createMethodCall(QStringLiteral("org.kde.KWin"), QStringLiteral("/Effects"), QStringLiteral("org.kde.kwin.Effects"), method);
    message << effect;
    QDBusConnection::sessionBus().asyncCall(message);
}
