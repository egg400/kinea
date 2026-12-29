// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp

// What to know before choosing settings: Kinea's own session, why it pauses
// after Plasma updates, and what to do when something goes wrong.
FormCard.FormCardPage {
    title: i18n("How Kinea Works")

    FormCard.FormHeader {
        title: i18n("Its own session")
    }
    FormCard.FormCard {
        FormCard.FormTextDelegate {
            icon.name: "system-switch-user"
            text: i18n("Kinea runs in the \"Plasma (Kinea)\" session")
            description: Backend.kineaSession
                ? i18n("You're in it now. Your normal Plasma session is still there: choose \"Plasma\" on the login screen to use it. Your panels, apps and settings are the same in both.")
                : i18n("Nothing changes in this session. To see Kinea, log out and choose \"Plasma (Kinea)\" on the login screen. Your panels, apps and settings are the same in both.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: "edit-undo"
            text: i18n("Going back is one login away")
            description: i18n("If something doesn't work in the Kinea session, log out and choose \"Plasma\" to use stock Plasma until a Kinea update fixes it.")
        }
    }

    FormCard.FormHeader {
        title: i18n("Plasma updates")
    }
    FormCard.FormCard {
        FormCard.FormTextDelegate {
            icon.name: "system-software-update"
            text: i18n("Made for your Plasma version")
            description: i18n("Kinea changes parts of Plasma itself, so every Plasma version needs a matching Kinea update. Kinea is usually updated before your distribution ships the new Plasma.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: "media-playback-pause"
            text: i18n("Kinea pauses itself when Plasma is newer")
            description: i18n("If Plasma updates before Kinea does, the Kinea session runs as stock Plasma and a notification tells you so. Your settings are kept, and Kinea comes back with its next update.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: "computer"
            text: i18n("How often it pauses depends on your distribution")
            description: i18n("Kinea pauses least on distributions that keep one Plasma version for a whole release, such as Kubuntu. It can pause more often on Fedora, which updates Plasma, Qt and KDE Frameworks during a release, and most often on rolling distributions, such as Arch Linux or openSUSE Tumbleweed.")
        }
    }

    FormCard.FormHeader {
        title: i18n("If something goes wrong")
    }
    FormCard.FormCard {
        FormCard.FormTextDelegate {
            icon.name: "search"
            text: i18n("Find out whether Kinea causes it")
            description: i18n("Turn off the Kinea settings that have to do with the problem. If it goes away, Kinea causes it; if it also happens in the normal Plasma session, it's a Plasma bug.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: "tools-report-bug"
            text: i18n("Report it")
            description: i18n("You can report any problem to Kinea, also one that turns out to be a Plasma bug. Kinea's settings have a button that opens the issue tracker and copies the details a bug report needs.")
        }
    }

    QQC2.Button {
        text: i18n("Next")
        icon.name: "go-next"
        Layout.alignment: Qt.AlignRight
        Layout.topMargin: Kirigami.Units.largeSpacing * 2
        Layout.rightMargin: Kirigami.Units.gridUnit
        Layout.bottomMargin: Kirigami.Units.largeSpacing
        onClicked: applicationWindow().nextPage("preset")
    }
}
