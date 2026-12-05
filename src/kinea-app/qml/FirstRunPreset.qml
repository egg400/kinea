// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp
import "catalog.js" as Catalog

// Kirigami Addons' Form*Delegates copy their inner control's state back
// with an assignment (root.checked = ..., currentIndex = ...), which replaces a
// property binding on them after the first change. So their state is set
// from a property of our own (current/value/valueIndex) by its change handler,
// and re-set after every click.
FormCard.FormCardPage {
    title: i18n("Choose a preset")

    FormCard.FormHeader {
        title: i18n("How much should Kinea change?")
    }
    FormCard.FormCard {
        Repeater {
            model: Catalog.presets
            delegate: ColumnLayout {
                id: presetDelegate
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 0

                FormCard.FormDelegateSeparator {
                    visible: presetDelegate.index > 0
                }
                FormCard.FormRadioDelegate {
                    id: presetRadio
                    readonly property bool current: applicationWindow().chosenPreset === presetDelegate.modelData.id
                    text: presetDelegate.modelData.title
                    description: presetDelegate.modelData.description
                    onToggled: {
                        if (checked) {
                            applicationWindow().chosenPreset = presetDelegate.modelData.id;
                        }
                        checked = current;
                    }
                    onCurrentChanged: checked = current
                    Component.onCompleted: checked = current
                }
            }
        }
    }

    FormCard.FormSectionText {
        text: i18n("You can switch every setting on or off afterwards, one by one.")
    }

    QQC2.Button {
        text: i18n("Next")
        icon.name: "go-next"
        Layout.alignment: Qt.AlignRight
        Layout.topMargin: Kirigami.Units.largeSpacing * 2
        Layout.rightMargin: Kirigami.Units.gridUnit
        Layout.bottomMargin: Kirigami.Units.largeSpacing
        onClicked: applicationWindow().nextPage("style")
    }
}
