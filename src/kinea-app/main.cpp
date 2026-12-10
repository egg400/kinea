/*
    SPDX-FileCopyrightText: 2026 Kinea contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include <KAboutData>
#include <KLocalizedQmlContext>
#include <KLocalizedString>

#include <QApplication>
#include <QCommandLineParser>
#include <QDir>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTimer>

#include "backend.h"

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    KLocalizedString::setApplicationDomain("kinea");

    KAboutData about(QStringLiteral("kinea"),
                     i18n("Kinea"),
                     QStringLiteral(KINEA_PACKAGE_VERSION),
                     i18n("A livelier, smoother KDE Plasma"),
                     KAboutLicense::GPL_V2);
    about.setLicense(KAboutLicense::GPL_V2, KAboutLicense::OrLaterVersions);
    about.setDesktopFileName(QStringLiteral("org.eggnos.Kinea"));
    KAboutData::setApplicationData(about);
    QApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("org.eggnos.Kinea")));

    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE")) {
        QQuickStyle::setStyle(QStringLiteral("org.kde.desktop"));
    }

    QCommandLineParser parser;
    about.setupCommandLine(&parser);
    const QCommandLineOption firstRunOption(QStringLiteral("first-run"),
                                            i18n("Show the first-run guide if it hasn't been completed in the Kinea session, else exit."));
    const QCommandLineOption screenshotOption(QStringLiteral("screenshot"),
                                              i18n("Render every page into this folder as PNG files, then exit (for development)."),
                                              QStringLiteral("folder"));
    const QCommandLineOption runQmlOption(QStringLiteral("run-qml"),
                                          i18n("Run this QML file instead of the app (for development tests)."),
                                          QStringLiteral("file"));
    parser.addOption(firstRunOption);
    parser.addOption(screenshotOption);
    parser.addOption(runQmlOption);
    parser.process(app);
    about.processCommandLine(&parser);

    // Autostarted with --first-run in every Plasma session: only the Kinea
    // session's first login shows the guide.
    if (parser.isSet(firstRunOption)) {
        KineaBackend backend;
        if (!backend.kineaSession() || backend.firstRunDone()) {
            return 0;
        }
    }

    QQmlApplicationEngine engine;
    KLocalization::setupLocalizedContext(&engine);

    if (parser.isSet(runQmlOption)) {
        QObject::connect(&engine, &QQmlApplicationEngine::quit, &app, &QCoreApplication::quit);
        engine.load(QUrl::fromLocalFile(parser.value(runQmlOption)));
        return engine.rootObjects().isEmpty() ? 1 : app.exec();
    }
    engine.loadFromModule("org.eggnos.kineaapp", "Main");
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }

    if (parser.isSet(screenshotOption)) {
        const QString folder = parser.value(screenshotOption);
        QDir().mkpath(folder);
        auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
        const QStringList pages = {QStringLiteral("settings"), QStringLiteral("welcome"), QStringLiteral("about"), QStringLiteral("preset"), QStringLiteral("style"), QStringLiteral("summary"),
                                   QStringLiteral("page:popups"), QStringLiteral("page:tasks"), QStringLiteral("page:panels"),
                                   QStringLiteral("page:windows"), QStringLiteral("page:performance"), QStringLiteral("page:experimental")};
        auto *index = new int(0);
        auto *timer = new QTimer(&app);
        timer->setInterval(700);
        QObject::connect(timer, &QTimer::timeout, &app, [=, &app]() {
            if (*index > 0) {
                QString name = pages.at(*index - 1);
                window->grabWindow().save(folder + QStringLiteral("/") + name.replace(QLatin1Char(':'), QLatin1Char('-')) + QStringLiteral(".png"));
            }
            if (*index == pages.size()) {
                app.quit();
                return;
            }
            // The settings and about pages are long: render all of them.
            const QString page = pages.at(*index);
            window->resize(window->width(), page == QLatin1String("settings") ? 1900 : (page == QLatin1String("about") ? 1500 : (page.startsWith(QLatin1String("page:")) ? 1100 : 792)));
            QMetaObject::invokeMethod(window, "showPage", Q_ARG(QVariant, pages.at(*index)));
            ++*index;
        });
        timer->start();
    }

    return app.exec();
}
