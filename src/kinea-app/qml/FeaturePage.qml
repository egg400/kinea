// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import org.eggnos.kineaapp
import "catalog.js" as Catalog

// The settings of one page of the catalog, under its section headers.
FormCard.FormCardPage {
    id: page

    required property var pageInfo

    title: pageInfo.title

    // Pages without sections show one untitled card.
    readonly property var sections: pageInfo.sections || [{ id: undefined, title: "" }]

    FormCard.FormCard {
        visible: !!page.pageInfo.note
        Layout.topMargin: Kirigami.Units.largeSpacing
        FormCard.FormTextDelegate {
            icon.name: "data-warning"
            text: page.pageInfo.note?.title ?? ""
            description: page.pageInfo.note?.text ?? ""
        }
    }

    Repeater {
        model: page.sections

        delegate: ColumnLayout {
            id: sectionDelegate
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 0

            FormCard.FormHeader {
                visible: sectionDelegate.modelData.title !== ""
                title: sectionDelegate.modelData.title
            }
            FormCard.FormCard {
                Layout.topMargin: sectionDelegate.modelData.title === "" ? Kirigami.Units.largeSpacing : 0
                Layout.bottomMargin: sectionDelegate.index === page.sections.length - 1 ? Kirigami.Units.largeSpacing : 0
                Repeater {
                    model: Catalog.featuresIn(Backend, page.pageInfo.id, sectionDelegate.modelData.id)
                    delegate: FeatureDelegate {
                        required property var modelData
                        feature: modelData
                    }
                }
            }
        }
    }
}
