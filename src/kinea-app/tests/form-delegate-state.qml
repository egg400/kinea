// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later
//
// Regression test for the Kirigami Addons form delegate pitfall (see the
// comment at the top of FeatureDelegate.qml): run with
//   QT_QPA_PLATFORM=offscreen build/<target>/out/kinea/bin/kinea --run-qml src/kinea-app/tests/form-delegate-state.qml
// "old" shows the bug (both radios selected, going back does nothing),
// "new" (what the app does) must alternate a/b on every click.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigamiaddons.formcard as FormCard

Item {
    id: root
    width: 400; height: 400
    property string preset: "a"

    // Old approach: property binding, re-set with Qt.binding after a click.
    component OldRadio: FormCard.FormRadioDelegate {
        required property string pid
        checked: root.preset === pid
        onToggled: { if (checked) root.preset = pid; checked = Qt.binding(() => root.preset === pid); }
    }
    // New approach: own property + change handler.
    component NewRadio: FormCard.FormRadioDelegate {
        required property string pid
        readonly property bool current: root.preset === pid
        onCurrentChanged: checked = current
        Component.onCompleted: checked = current
        onToggled: { if (checked) root.preset = pid; checked = current; }
    }

    // As in the app: each radio in its own layout (with its separator).
    ColumnLayout {
        ColumnLayout { OldRadio { id: oldA; pid: "a" } }
        ColumnLayout { OldRadio { id: oldB; pid: "b" } }
    }
    ColumnLayout {
        y: 200
        ColumnLayout { NewRadio { id: newA; pid: "a" } }
        ColumnLayout { NewRadio { id: newB; pid: "b" } }
    }

    // A user click: the control checks itself, then emits toggled().
    function click(r) { if (!r.checked) { r.checked = true; r.toggled(); } }
    function state(label, a, b) { return label + " a=" + a.checked + " b=" + b.checked + " preset=" + root.preset; }

    Component.onCompleted: Qt.callLater(run)
    function run() {
        const steps = [["old", oldA, oldB], ["new", newA, newB]];
        for (const [name, a, b] of steps) {
            root.preset = "a";
            console.log(state(name + " start      ", a, b));
            click(b); console.log(state(name + " click b    ", a, b));
            click(a); console.log(state(name + " click a    ", a, b));
            click(b); console.log(state(name + " click b    ", a, b));
        }
        Qt.quit();
    }
}
