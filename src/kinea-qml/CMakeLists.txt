# SPDX-FileCopyrightText: 2026 Kinea contributors
# SPDX-License-Identifier: GPL-2.0-or-later
#
# org.eggnos.kinea: Kinea's runtime settings for the patched Plasma QML.
# Built in the build container (scripts/build-kinea-qml.sh), installed in the
# overlay at lib/qt6/qml/org/eggnos/kinea/ (found through QML_IMPORT_PATH).

cmake_minimum_required(VERSION 3.22)
project(kinea-qml LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml)
find_package(KF6Config REQUIRED)
find_package(Plasma REQUIRED)

qt_standard_project_setup(REQUIRES 6.8)

qt_add_qml_module(kineaplugin
    URI org.eggnos.kinea
    VERSION 1.0
    PLUGIN_TARGET kineaplugin
    NO_PLUGIN_OPTIONAL
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/org/eggnos/kinea
    SOURCES
        settings.h
        settings.cpp
        popups.h
        popups.cpp
)

target_link_libraries(kineaplugin PRIVATE Qt6::Core Qt6::Qml Qt6::Gui KF6::ConfigCore Plasma::Plasma)
