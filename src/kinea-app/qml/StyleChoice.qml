// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp

// The Plasma Style choice: Kinea Dark, Kinea Light (the one matching the
// colour scheme first), or another style (the current or previous one).
// `selected` is the chosen style id; `toggledTo(id)` reports a click.
// See FeatureDelegate.qml for why `checked` is set from handlers.
ColumnLayout {
    id: choice

    required property string selected
    // The non-Kinea style offered as the third choice.
    required property string otherStyle
    property string otherDescription: ""
    // Label the other style "(no change)" (first-run guide).
    property bool markUnchanged: false

    signal toggledTo(string id)

    readonly property var options: {
        Backend.revision;
        const first = Backend.matchingKineaStyle;
        const second = first === "Kinea-Dark" ? "Kinea-Light" : "Kinea-Dark";
        return [
            { id: first, title: Backend.styleName(first), description: i18n("Matches your colours") },
            { id: second, title: Backend.styleName(second), description: "" },
            { id: otherStyle, title: markUnchanged ? i18n("%1 (no change)", Backend.styleName(otherStyle)) : Backend.styleName(otherStyle), description: otherDescription },
        ].filter(o => o.id !== "" && Backend.styleInstalled(o.id));
    }

    Layout.fillWidth: true
    spacing: 0

    Repeater {
        model: choice.options
        delegate: ColumnLayout {
            id: optionDelegate
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 0

            FormCard.FormDelegateSeparator {
                visible: optionDelegate.index > 0
            }
            FormCard.FormRadioDelegate {
                readonly property bool current: choice.selected === optionDelegate.modelData.id
                text: optionDelegate.modelData.title
                description: optionDelegate.modelData.description
                onToggled: {
                    if (checked) {
                        choice.toggledTo(optionDelegate.modelData.id);
                    }
                    checked = current;
                }
                onCurrentChanged: checked = current
                Component.onCompleted: checked = current
            }
        }
    }
}
