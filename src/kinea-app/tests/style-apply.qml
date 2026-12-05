// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later
//
// Test of the Plasma Style apply/restore logic. Run with a throwaway
// XDG_CONFIG_HOME and a stand-in plasma-apply-desktoptheme on PATH that
// only writes plasmarc; prints PASS/FAIL.

import QtQuick
import org.eggnos.kineaapp

Item {
    property int step: 0
    property string initialStyle: ""
    function check(what, ok) { console.log((ok ? "PASS " : "FAIL ") + what); }
    Timer {
        interval: 400; repeat: true; running: true
        onTriggered: {
            switch (step++) {
            case 0:
                initialStyle = Backend.plasmaStyle;
                check("starts on a non-Kinea style (" + initialStyle + ")", initialStyle !== "" && !Backend.isKineaStyle(initialStyle));
                check("Kinea-Dark installed", Backend.styleInstalled("Kinea-Dark"));
                check("name", Backend.styleName("Kinea-Dark") === "Kinea Dark");
                Backend.applyStyle("Kinea-Dark"); break;
            case 1:
                check("applied Kinea-Dark", Backend.plasmaStyle === "Kinea-Dark");
                check("remembers it", Backend.previousStyle === initialStyle);
                Backend.applyStyle("Kinea-Light"); break;
            case 2:
                check("switched to Kinea-Light", Backend.plasmaStyle === "Kinea-Light");
                check("still remembers it", Backend.previousStyle === initialStyle);
                Backend.restorePreviousStyle(); break;
            case 3:
                check("restored it", Backend.plasmaStyle === initialStyle);
                check("forgot previous", Backend.previousStyle === "");
                Qt.quit();
            }
        }
    }
}
