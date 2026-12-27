// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp
import "catalog.js" as Catalog

FormCard.FormCardPage {
    id: page

    title: i18n("Summary")

    readonly property string preset: applicationWindow().chosenPreset
    readonly property string style: applicationWindow().chosenStyle

    FormCard.FormHeader {
        title: i18n("What will be on")
    }
    FormCard.FormCard {
        Repeater {
            // Pages with settings the presets change.
            model: Catalog.pages.filter(p => Catalog.featuresIn(Backend, p.id).some(f => !Catalog.isOptIn(f)))
            delegate: ColumnLayout {
                id: categoryDelegate
                required property var modelData
                required property int index
                readonly property var included: Catalog.featuresIn(Backend, modelData.id).filter(f => !Catalog.isOptIn(f) && Catalog.presetIncludes(page.preset, f))
                Layout.fillWidth: true
                spacing: 0

                FormCard.FormDelegateSeparator {
                    visible: categoryDelegate.index > 0
                }
                FormCard.FormTextDelegate {
                    icon.name: categoryDelegate.included.length > 0 ? "checkmark" : "dialog-cancel"
                    text: categoryDelegate.modelData.title
                    description: categoryDelegate.included.length > 0
                        ? categoryDelegate.included.map(f => f.title).join(", ")
                        : i18n("Off: as in stock Plasma")
                }
            }
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: Backend.isKineaStyle(page.style) ? "checkmark" : "dialog-cancel"
            text: i18n("Plasma Style")
            description: page.style === Backend.plasmaStyle
                ? i18n("%1, unchanged", Backend.styleName(page.style))
                : i18n("%1, instead of %2", Backend.styleName(page.style), Backend.styleName(Backend.plasmaStyle))
        }
    }

    FormCard.FormHeader {
        title: i18n("Good to know")
    }
    FormCard.FormCard {
        FormCard.FormTextDelegate {
            visible: !Backend.kineaSession
            icon.name: "system-log-out"
            text: i18n("Log out to see Kinea")
            description: i18n("This is the normal Plasma session, which Kinea leaves alone. Log out and choose \"Plasma (Kinea)\" on the login screen.")
        }
        FormCard.FormDelegateSeparator {
            visible: !Backend.kineaSession
        }
        FormCard.FormTextDelegate {
            icon.name: "configure"
            text: i18n("Change it any time")
            description: i18n("Open Kinea from your app menu to switch settings on or off. In the Kinea session, most changes apply right away.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: "chronometer"
            text: i18n("Less motion")
            description: i18n("Kinea follows Plasma's animation speed in System Settings; \"Instant\" turns animations off everywhere.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            icon.name: "system-switch-user"
            text: i18n("Going back")
            description: i18n("Choose \"Plasma\" on the login screen for your normal session, untouched by Kinea.")
        }
    }

    QQC2.Button {
        text: i18n("Finish")
        icon.name: "dialog-ok-apply"
        Layout.alignment: Qt.AlignRight
        Layout.topMargin: Kirigami.Units.largeSpacing * 2
        Layout.rightMargin: Kirigami.Units.gridUnit
        Layout.bottomMargin: Kirigami.Units.largeSpacing
        onClicked: {
            Catalog.applyPreset(Backend, page.preset);
            Backend.applyStyle(page.style);
            Backend.setFirstRunDone();
            applicationWindow().showPage("settings");
        }
    }
}
