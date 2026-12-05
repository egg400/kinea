// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp
import "catalog.js" as Catalog

// One setting: its switch, its options while it's on, and a hint when a
// setting it works best with is off.
//
// Kirigami Addons' Form*Delegates copy their inner control's state back
// with an assignment (root.checked = ..., currentIndex = ...), which replaces a
// property binding on them after the first change. So their state is set
// from a property of our own (current/value/valueIndex) by its change handler,
// and re-set after every click.
ColumnLayout {
    id: delegate

    required property var feature
    required property int index

    readonly property bool on: {
        Backend.revision;
        return Catalog.isOn(Backend, feature);
    }
    readonly property var recommended: feature.recommends ? Catalog.featureById(feature.recommends) : null
    readonly property bool recommendationMissing: {
        Backend.revision;
        return on && recommended !== null && !Catalog.isOn(Backend, recommended);
    }

    Layout.fillWidth: true
    spacing: 0

    FormCard.FormDelegateSeparator {
        visible: delegate.index > 0
    }

    FormCard.FormSwitchDelegate {
        id: toggle
        text: delegate.feature.title
        description: delegate.feature.description
        onToggled: {
            Catalog.setOn(Backend, delegate.feature, checked);
            checked = current;
        }
        readonly property bool current: delegate.on
        onCurrentChanged: checked = current
        Component.onCompleted: checked = current
    }

    Repeater {
        model: delegate.on ? (delegate.feature.options || []) : []

        delegate: Loader {
            id: optionLoader
            required property var modelData
            Layout.fillWidth: true
            sourceComponent: modelData.type === "switch" ? optionSwitch : optionChoice

            Component {
                id: optionSwitch
                FormCard.FormSwitchDelegate {
                    id: optionSwitchItem
                    readonly property bool value: {
                        Backend.revision;
                        return String(Catalog.optionValue(Backend, delegate.feature, optionLoader.modelData)) === "true";
                    }
                    leftPadding: Kirigami.Units.gridUnit * 2
                    text: optionLoader.modelData.title
                    onToggled: {
                        Catalog.setOptionValue(Backend, delegate.feature, optionLoader.modelData, checked);
                        checked = value;
                    }
                    onValueChanged: checked = value
                    Component.onCompleted: checked = value
                }
            }
            Component {
                id: optionChoice
                FormCard.FormComboBoxDelegate {
                    id: optionChoiceItem
                    readonly property int valueIndex: {
                        Backend.revision;
                        const value = String(Catalog.optionValue(Backend, delegate.feature, optionLoader.modelData));
                        return Math.max(0, optionLoader.modelData.values.findIndex(v => String(v.value) === value));
                    }
                    leftPadding: Kirigami.Units.gridUnit * 2
                    text: optionLoader.modelData.title
                    model: optionLoader.modelData.values
                    textRole: "label"
                    valueRole: "value"
                    onActivated: index => {
                        Catalog.setOptionValue(Backend, delegate.feature, optionLoader.modelData,
                                               optionLoader.modelData.values[index].value);
                        currentIndex = valueIndex;
                    }
                    onValueIndexChanged: currentIndex = valueIndex
                    Component.onCompleted: currentIndex = valueIndex
                }
            }
        }
    }

    FormCard.FormButtonDelegate {
        visible: delegate.recommendationMissing
        leftPadding: Kirigami.Units.gridUnit * 2
        icon.name: "dialog-information"
        text: i18n("Works best with \"%1\"", delegate.recommended ? delegate.recommended.title : "")
        description: i18n("Turn it on")
        onClicked: Catalog.setOn(Backend, delegate.recommended, true)
    }
}
