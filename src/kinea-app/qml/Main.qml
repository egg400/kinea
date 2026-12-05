// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import org.kde.kirigami as Kirigami

import org.eggnos.kineaapp

Kirigami.ApplicationWindow {
    id: root

    // The preset chosen in the first-run guide.
    property string chosenPreset: "everything"
    // The Plasma Style chosen in the first-run guide (the current one = keep).
    property string chosenStyle: Backend.plasmaStyle

    title: i18n("Kinea")
    width: Kirigami.Units.gridUnit * 38
    height: Kirigami.Units.gridUnit * 44
    minimumWidth: Kirigami.Units.gridUnit * 22
    minimumHeight: Kirigami.Units.gridUnit * 24

    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.ToolBar
    pageStack.columnView.columnResizeMode: Kirigami.ColumnView.SingleColumn

    Component {
        id: settingsPage
        SettingsPage {}
    }
    Component {
        id: welcomePage
        FirstRunWelcome {}
    }
    Component {
        id: aboutPage
        FirstRunAbout {}
    }
    Component {
        id: presetPage
        FirstRunPreset {}
    }
    Component {
        id: stylePage
        FirstRunStyle {}
    }
    Component {
        id: summaryPage
        FirstRunSummary {}
    }

    // First-run guide: welcome -> about -> preset -> style -> summary; the
    // summary's Finish applies the preset and opens the settings. Shown until
    // it is finished, also when Kinea is opened in the normal Plasma session.
    function showPage(name) {
        const pages = {
            settings: settingsPage,
            welcome: welcomePage,
            about: aboutPage,
            preset: presetPage,
            style: stylePage,
            summary: summaryPage,
        };
        pageStack.clear();
        pageStack.push(pages[name]);
    }

    function nextPage(name) {
        const pages = { about: aboutPage, preset: presetPage, style: stylePage, summary: summaryPage };
        pageStack.push(pages[name]);
    }

    Component.onCompleted: showPage(Backend.firstRunDone ? "settings" : "welcome")
}
