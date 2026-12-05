// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp

FormCard.FormCardPage {
    title: i18n("Welcome to Kinea")

    Kirigami.Icon {
        source: "org.eggnos.Kinea"
        implicitWidth: Kirigami.Units.iconSizes.enormous
        implicitHeight: Kirigami.Units.iconSizes.enormous
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Kirigami.Units.gridUnit
    }

    Kirigami.Heading {
        text: i18n("A livelier, smoother Plasma")
        level: 1
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.largeSpacing
    }

    FormCard.FormCard {
        Layout.topMargin: Kirigami.Units.largeSpacing * 2
        FormCard.FormTextDelegate {
            icon.name: "input-mouse"
            text: i18n("Plasma reacts to you")
            description: i18n("Buttons and icons react when you press them, and popups appear the moment you click.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: "transform-move"
            text: i18n("Smoother motion")
            description: i18n("Apps slide into the task manager, and popups and windows move with smoother curves.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: "speedometer"
            text: i18n("Fixes and optimizations")
            description: i18n("Popups open and close faster, and a few long-standing bugs are fixed.")
        }
    }

    QQC2.Button {
        text: i18n("Next")
        icon.name: "go-next"
        Layout.alignment: Qt.AlignRight
        Layout.topMargin: Kirigami.Units.largeSpacing * 2
        Layout.rightMargin: Kirigami.Units.gridUnit
        Layout.bottomMargin: Kirigami.Units.largeSpacing
        onClicked: applicationWindow().nextPage("about")
    }
}
