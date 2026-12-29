// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp

// Which session this is, and whether Kinea's changes are loaded in it.
FormCard.FormCard {
    id: card

    readonly property string state: !Backend.kineaSession ? "otherSession"
        : (Backend.overlayActive ? "active" : "stock")

    FormCard.FormTextDelegate {
        icon.name: card.state === "active" ? "dialog-ok-apply"
            : (card.state === "stock" ? "dialog-warning" : "dialog-information")
        text: {
            switch (card.state) {
            case "active":
                return i18n("Kinea is active");
            case "stock":
                return i18n("Kinea is running as stock Plasma");
            default:
                return i18n("This is the normal Plasma session");
            }
        }
        description: {
            switch (card.state) {
            case "active":
                return i18n("Most changes apply right away.");
            case "stock":
                return i18n("Your distro updated Plasma or Qt, and this Kinea package has no build for the versions you have now. Kinea's changes come back with one of the next updates.")
                    + (Backend.overlayOffReason ? "\n" + Backend.overlayOffReason : "");
            default:
                return i18n("Kinea's changes only load in its own session. You can change the settings here; to see them, log out and choose \"Plasma (Kinea)\" on the login screen.");
            }
        }
    }
    FormCard.FormDelegateSeparator {
        visible: card.state === "otherSession"
    }
    FormCard.FormButtonDelegate {
        visible: card.state === "otherSession"
        icon.name: "system-log-out"
        text: i18n("Log Out…")
        onClicked: Backend.promptLogout()
    }
}
