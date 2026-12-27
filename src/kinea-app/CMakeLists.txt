# SPDX-FileCopyrightText: 2026 Kinea contributors
# SPDX-License-Identifier: GPL-2.0-or-later
#
# The Kinea app: settings, presets and the first-run guide. Built in the
# build container with scripts/build-kinea-app.sh; installed in the overlay
# at bin/kinea (QML compiled in, so it also runs in the normal Plasma session).

cmake_minimum_required(VERSION 3.22)
project(kinea-app VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Widgets Qml Quick QuickControls2 DBus)
find_package(KF6Config REQUIRED)
find_package(KF6CoreAddons REQUIRED)
find_package(KF6I18n REQUIRED)

qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(kinea
    main.cpp
)

qt_add_qml_module(kinea
    URI org.eggnos.kineaapp
    VERSION 1.0
    SOURCES
        backend.h
        backend.cpp
    QML_FILES
        qml/Main.qml
        qml/catalog.js
        qml/SettingsPage.qml
        qml/FeatureDelegate.qml
        qml/FeaturePage.qml
        qml/StatusCard.qml
        qml/FirstRunWelcome.qml
        qml/FirstRunAbout.qml
        qml/FirstRunPreset.qml
        qml/FirstRunSummary.qml
        qml/FirstRunStyle.qml
        qml/StyleChoice.qml
)

# QML as bytecode only, without generated C++: that code calls Qt's private
# API, which ties the app to one Qt minor version. The app has to start with
# any Qt 6, so it can say why Kinea is paused after a Qt update.
set_target_properties(kinea PROPERTIES QT_QMLCACHEGEN_ARGUMENTS "--only-bytecode")

# The package version with its revision (e.g. 1.0.0-1), shown in the app and in
# bug report info; scripts/build-kinea-app.sh passes it.
set(KINEA_PACKAGE_VERSION "${PROJECT_VERSION}" CACHE STRING "Kinea package version")
target_compile_definitions(kinea PRIVATE KINEA_PACKAGE_VERSION="${KINEA_PACKAGE_VERSION}" TRANSLATION_DOMAIN="kinea")

target_link_libraries(kinea PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::DBus
    KF6::ConfigCore KF6::CoreAddons KF6::I18n KF6::I18nQml
)
