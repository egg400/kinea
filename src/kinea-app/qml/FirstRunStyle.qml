// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp

// Offers Kinea's Plasma Style. Nothing changes until Finish; the default is
// to keep the current style.
FormCard.FormCardPage {
    title: i18n("Plasma Style")

    FormCard.FormHeader {
        title: i18n("Use the Kinea style?")
    }
    FormCard.FormCard {
        FormCard.FormTextDelegate {
            text: i18n("Kinea comes with its own Plasma Style")
            description: i18n("Based on Breeze, made to go with Kinea's feedback and motion. It changes the panel, popups and widgets; your colours, icons and window decorations stay as they are.")
        }
        FormCard.FormDelegateSeparator {}
        StyleChoice {
            selected: applicationWindow().chosenStyle
            otherStyle: Backend.isKineaStyle(Backend.plasmaStyle) ? "" : Backend.plasmaStyle
            otherDescription: i18n("Your current style")
            markUnchanged: true
            onToggledTo: id => applicationWindow().chosenStyle = id
        }
    }

    FormCard.FormSectionText {
        text: i18n("You can change this later in Kinea or in System Settings → Colors & Themes → Plasma Style.")
    }

    QQC2.Button {
        text: i18n("Next")
        icon.name: "go-next"
        Layout.alignment: Qt.AlignRight
        Layout.topMargin: Kirigami.Units.largeSpacing * 2
        Layout.rightMargin: Kirigami.Units.gridUnit
        Layout.bottomMargin: Kirigami.Units.largeSpacing
        onClicked: applicationWindow().nextPage("summary")
    }
}
