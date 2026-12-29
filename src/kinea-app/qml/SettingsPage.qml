// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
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
    id: page

    title: i18n("Kinea")

    readonly property string issueTrackerUrl: "https://github.com/egg400/kinea/issues/new/choose"

    // Copies the bug report details (Backend adds versions and the session)
    // with every setting's state.
    function copyBugReportInfo() {
        const settings = Catalog.availableFeatures(Backend).map(f => {
            let line = f.id + ": " + (Catalog.isOn(Backend, f) ? "on" : "off");
            for (const o of (f.options || [])) {
                line += ", " + o.key + "=" + Catalog.optionValue(Backend, f, o);
            }
            return line;
        });
        Backend.copyBugReportInfo("Settings (preset: " + (currentPreset || "custom") + "):\n" + settings.join("\n"));
        applicationWindow().showPassiveNotification(i18n("Bug report details copied to the clipboard"));
    }

    readonly property string currentPreset: {
        Backend.revision;
        return Catalog.currentPreset(Backend);
    }

    StatusCard {
        Layout.topMargin: Kirigami.Units.largeSpacing
    }

    FormCard.FormHeader {
        title: i18n("Presets")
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
                    readonly property bool current: page.currentPreset === presetDelegate.modelData.id
                    text: presetDelegate.modelData.title
                    description: presetDelegate.modelData.description
                    onToggled: {
                        if (checked) {
                            Catalog.applyPreset(Backend, presetDelegate.modelData.id);
                        }
                        checked = current;
                    }
                    onCurrentChanged: checked = current
                    Component.onCompleted: checked = current
                }
            }
        }
    }

    FormCard.FormHeader {
        title: i18n("Settings")
    }
    FormCard.FormCard {
        Repeater {
            model: Catalog.pages
            delegate: ColumnLayout {
                id: pageDelegate
                required property var modelData
                required property int index
                readonly property var pageFeatures: Catalog.featuresIn(Backend, modelData.id)
                readonly property int onCount: {
                    Backend.revision;
                    return pageFeatures.filter(f => Catalog.isOn(Backend, f)).length;
                }
                Layout.fillWidth: true
                spacing: 0

                FormCard.FormDelegateSeparator {
                    visible: pageDelegate.index > 0
                }
                FormCard.FormButtonDelegate {
                    icon.name: pageDelegate.modelData.icon
                    text: pageDelegate.modelData.title
                    description: pageDelegate.onCount === pageDelegate.pageFeatures.length
                        ? i18n("All on")
                        : pageDelegate.onCount === 0
                            ? i18n("All off")
                            : i18n("%1 of %2 on", pageDelegate.onCount, pageDelegate.pageFeatures.length)
                    onClicked: applicationWindow().pageStack.push(featurePage, { pageInfo: pageDelegate.modelData })
                }
            }
        }
    }

    Component {
        id: featurePage
        FeaturePage {}
    }

    FormCard.FormHeader {
        title: i18n("Plasma Style")
    }
    FormCard.FormCard {
        StyleChoice {
            selected: Backend.plasmaStyle
            // The style to go back to: the current one, or the one before Kinea's.
            otherStyle: Backend.isKineaStyle(Backend.plasmaStyle) ? (Backend.previousStyle || "default") : Backend.plasmaStyle
            otherDescription: Backend.isKineaStyle(Backend.plasmaStyle) ? i18n("The style you used before") : i18n("In use")
            onToggledTo: id => {
                if (Backend.isKineaStyle(id)) {
                    Backend.applyStyle(id);
                } else {
                    Backend.restorePreviousStyle();
                }
            }
        }
    }

    FormCard.FormHeader {
        title: i18n("Less motion")
    }
    FormCard.FormCard {
        FormCard.FormTextDelegate {
            text: i18n("Kinea follows Plasma's animation speed")
            description: i18n("\"Instant\" turns animations off; the fixes keep working.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormButtonDelegate {
            icon.name: "chronometer"
            text: i18n("Open animation speed settings")
            onClicked: Backend.openAnimationSettings()
        }
    }

    FormCard.FormHeader {
        title: i18n("Problems")
    }
    FormCard.FormCard {
        FormCard.FormTextDelegate {
            text: i18n("Find out whether Kinea causes it")
            description: i18n("Turn off the settings related to the problem, or choose \"Nothing\". If the problem goes away, Kinea causes it. If it also happens in the normal Plasma session, it's a Plasma bug, which you can also report to KDE.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormTextDelegate {
            text: i18n("Report it to Kinea")
            description: i18n("Any problem is welcome, also a Plasma bug. Include what you did, what happened, and the details Kinea copies for you.")
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormButtonDelegate {
            icon.name: "tools-report-bug"
            text: i18n("Report a Bug…")
            description: i18n("Copies the details and opens Kinea's issue tracker on GitHub")
            onClicked: {
                page.copyBugReportInfo();
                Qt.openUrlExternally(page.issueTrackerUrl);
            }
        }
        FormCard.FormDelegateSeparator {}
        FormCard.FormButtonDelegate {
            icon.name: "edit-copy"
            text: i18n("Copy details for a bug report")
            description: i18n("Versions, distribution, session and Kinea's settings")
            onClicked: page.copyBugReportInfo()
        }
    }

    FormCard.FormHeader {
        title: i18n("About")
    }
    FormCard.FormCard {
        Layout.bottomMargin: Kirigami.Units.largeSpacing
        FormCard.FormTextDelegate {
            text: i18n("Kinea %1", Backend.version)
            description: (Backend.otherPackageVersion
                    ? i18n("The installed package, %1, also has a newer build, made for newer versions of Plasma or Qt. Kinea uses it once your distribution has updated them.", Backend.otherPackageVersion) + "\n"
                    : "")
                + i18n("An add-on for KDE Plasma. Free software under the GNU GPL, version 2 or later.")
        }
    }
}
