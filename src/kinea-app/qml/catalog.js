// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later
//
// Every Kinea setting the app shows (docs/patch-map.md has the patches behind
// each), grouped into pages by the part of Plasma they change; a page's
// sections and note are shown on it. Settings with defaultOn: false are off by
// default and left alone by the presets; those with fix: true make up the
// "Bugfixes and optimizations only" preset. Kinds:
// - "feature": kinearc [Features] <key>, default true (or defaultOn).
// - "popupSlide": kinearc PopupSlide plus the kinea_popupslide effect
//   (kwinrc [Plugins]); they must switch together (QML asks KWin for its stock
//   slide when off, and Kinea's effect must not slide the popups as well).
// - "effectMotion": a KWin effect's KineaMotion option (false = stock).
// Settings with needs are only there while that Backend property is true; go
// through availableFeatures() instead of features.
// Options (shown while their feature is on) are kwinrc [Effect-<effect>] keys.
// Texts are user-facing; keep them in line with the Kinea docs.

.pragma library

var pages = [
    {
        id: "popups",
        title: "Popups and tooltips",
        icon: "show-dialogs",
        sections: [
            { id: "popups", title: "Popups" },
            { id: "tooltips", title: "Tooltips" },
        ],
    },
    {
        id: "tasks",
        title: "Task manager",
        icon: "preferences-desktop-launch-feedback",
    },
    {
        id: "panels",
        title: "Panels and widgets",
        icon: "preferences-desktop-plasma",
    },
    {
        id: "windows",
        title: "Windows",
        icon: "preferences-system-windows",
    },
    {
        id: "performance",
        title: "Performance",
        icon: "speedometer",
    },
    {
        id: "experimental",
        title: "Experimental",
        icon: "applications-science",
        note: {
            title: "Still being worked on",
            text: "These may change or be removed in a later version.",
        },
    },
];

var features = [
    // Popups and tooltips
    {
        id: "popupSlide", page: "popups", section: "popups", kind: "popupSlide", key: "PopupSlide", effect: "kinea_popupslide",
        title: "Popup slide",
        description: "Popups slide out of their panel.",
        options: [
            {
                type: "choice", key: "Distance", defaultValue: "Panel",
                title: "Slide in from",
                values: [
                    { value: "Panel", label: "The panel" },
                    { value: "ScreenEdge", label: "The screen edge" },
                ],
            },
        ],
    },
    {
        id: "instantPopups", page: "popups", section: "popups", fix: true, kind: "feature", key: "InstantPopups",
        title: "Instant popups",
        description: "Popups open the moment you click.",
    },
    {
        id: "fasterPopupClosing", page: "popups", section: "popups", fix: true, kind: "feature", key: "FasterPopupClosing",
        title: "Faster popup closing",
        description: "Popups close without a short freeze.",
    },
    {
        id: "popupsAvoidPanels", page: "popups", section: "popups", fix: true, kind: "feature", key: "PopupsAvoidPanels",
        title: "Popups avoid all panels",
        description: "Popups don't cover your other panels.",
    },
    {
        id: "calendarKeepsPlace", page: "popups", section: "popups", fix: true, kind: "feature", key: "CalendarKeepsPlace",
        title: "Smoother calendar",
        description: "The calendar opens without resetting, unless you browsed to another month.",
    },
    {
        id: "menuFade", page: "popups", section: "popups", kind: "effectMotion", effect: "fadingpopups",
        title: "Menu fade",
        description: "Menus and tooltips fade in more smoothly.",
    },
    {
        id: "hideOpenPopupLine", page: "popups", section: "popups", kind: "feature", key: "HideOpenPopupLine",
        title: "No open-popup line",
        description: "A widget with an open popup shows no line under it.",
    },
    {
        id: "floatingTooltips", page: "popups", section: "tooltips", fix: true, kind: "feature", key: "FloatingTooltips",
        title: "Floating tooltips",
        description: "On a floating panel, tooltips float like popups.",
    },
    {
        id: "sidePanelTooltips", page: "popups", section: "tooltips", fix: true, kind: "feature", key: "SidePanelTooltips",
        title: "Tooltips line up with side panels",
        description: "Tooltips on a side panel line up with their icon.",
    },

    // Task manager
    {
        id: "taskOpenClose", page: "tasks", kind: "feature", key: "TaskOpenClose",
        title: "Apps slide into the task manager",
        description: "Apps slide in when they open and out when they close.",
        recommends: "smoothPanelResizing",
    },
    {
        id: "taskPressShrink", page: "tasks", kind: "feature", key: "TaskPressShrink",
        title: "Press feedback on task icons",
        description: "Icons shrink slightly while pressed.",
    },
    {
        id: "taskStateFades", page: "tasks", kind: "feature", key: "TaskStateFades",
        title: "Smooth task states",
        description: "Task backgrounds fade when they change, for example on hover.",
    },
    {
        id: "launchPulse", page: "tasks", kind: "feature", key: "LaunchPulse",
        title: "Launch pulse",
        description: "Starting apps pulse instead of showing a spinner.",
    },
    {
        id: "restoreOnClickedScreen", page: "tasks", kind: "feature", key: "RestoreOnClickedScreen", defaultOn: false,
        title: "Restore on the clicked screen",
        description: "With a panel on each screen, minimized apps come back on the screen you clicked.",
    },

    // Panels and widgets
    {
        id: "panelButtonFeedback", page: "panels", kind: "feature", key: "PanelButtonFeedback",
        title: "Panel button feedback",
        description: "Buttons such as the app menu and the clock light up on hover and shrink when pressed.",
    },
    {
        id: "trayFeedback", page: "panels", kind: "feature", key: "TrayFeedback",
        title: "System tray feedback",
        description: "Tray icons light up on hover.",
    },
    {
        id: "smoothPanelResizing", page: "panels", fix: true, kind: "feature", key: "SmoothPanelResizing",
        title: "Smooth panel resizing",
        description: "Panels that fit their content resize smoothly. A thin strip past their ends no longer lets clicks through.",
    },

    // Windows
    {
        id: "minimizeRestore", page: "windows", kind: "effectMotion", effect: "squash",
        title: "Minimize and restore",
        description: "Windows shrink into their task icon with a smooth curve.",
        options: [
            { type: "switch", key: "RestoreOvershoot", defaultValue: false, title: "Small bounce when restoring" },
        ],
    },
    {
        id: "minimizeTargets", page: "windows", fix: true, kind: "feature", key: "MinimizeTargets",
        title: "Reliable minimize animation",
        description: "Windows always minimize into their icon, even with a task manager on each screen.",
    },
    {
        id: "maximize", page: "windows", kind: "effectMotion", effect: "maximize",
        title: "Maximize",
        description: "Windows stretch to their new size smoothly.",
        options: [
            {
                type: "choice", key: "Duration", defaultValue: 350,
                title: "Speed",
                values: [
                    { value: 350, label: "Normal" },
                    { value: 500, label: "Slower" },
                ],
            },
        ],
    },

    // Performance
    {
        id: "fewerRedraws", page: "performance", fix: true, kind: "feature", key: "FewerRedraws",
        title: "Fewer redraws",
        description: "Plasma reuses what it already drew instead of drawing it again.",
    },
    {
        id: "deferThemeCacheSaves", page: "performance", fix: true, kind: "feature", key: "DeferThemeCacheSaves",
        title: "No stutter during animations",
        description: "Plasma saves its cache while you aren't using it.",
        needs: "themeCacheOnDisk",
    },

    // Experimental
    {
        id: "editModeSidebar", page: "experimental", kind: "feature", key: "EditModeSidebar", defaultOn: false,
        title: "Edit mode: widgets sidebar",
        description: "\"Add or Manage Widgets\" opens as a sidebar instead of a separate window.",
    },
    {
        id: "editModePanelSettings", page: "experimental", kind: "feature", key: "EditModePanelSettings", defaultOn: false,
        title: "Edit mode: panel settings in the desktop",
        description: "Panel settings slide out from the panel instead of opening a separate window.",
    },
    {
        id: "systemCenter", page: "experimental", kind: "feature", key: "SystemCenter", defaultOn: false,
        title: "System center",
        description: "The system tray becomes a few status icons that open quick settings. App icons move behind an arrow.",
    },
    {
        id: "smoothIconSizes", page: "experimental", kind: "feature", key: "SmoothIconSizes", defaultOn: false,
        title: "Smooth icon sizes",
        description: "Task manager icons scale with the panel's height instead of jumping between a few sizes.",
        options: [
            {
                type: "choice", key: "SmoothIconSizeFactor", defaultValue: 1.0,
                title: "Icon size",
                values: [
                    { value: 0.8, label: "80%" },
                    { value: 0.85, label: "85%" },
                    { value: 0.9, label: "90%" },
                    { value: 0.95, label: "95%" },
                    { value: 1.0, label: "100%" },
                    { value: 1.05, label: "105%" },
                    { value: 1.1, label: "110%" },
                ],
            },
        ],
    },
];

var presets = [
    {
        id: "everything",
        title: "Everything",
        description: "All of Kinea, with defaults most people are comfortable with.",
    },
    {
        id: "fixesOnly",
        title: "Bugfixes and optimizations only",
        description: "Plasma looks and moves exactly as stock Plasma, but popups open faster and a few long-standing bugs are fixed.",
    },
    {
        id: "nothing",
        title: "Nothing",
        description: "Everything starts off, as in stock Plasma. Turn on what you want afterwards, one by one.",
    },
];

function featureById(id) {
    for (const f of features) {
        if (f.id === id) {
            return f;
        }
    }
    return null;
}

function pageById(id) {
    return pages.find(p => p.id === id) || null;
}

// Off by default and left alone by the presets.
function isOptIn(f) {
    return f.defaultOn === false;
}

function availableFeatures(backend) {
    return features.filter(f => !f.needs || backend[f.needs]);
}

function featuresIn(backend, page, section) {
    return availableFeatures(backend).filter(f => f.page === page && (section === undefined || f.section === section));
}

function isOn(backend, f) {
    switch (f.kind) {
    case "feature":
        return backend.feature(f.key, f.defaultOn !== false);
    case "popupSlide":
        return backend.feature(f.key) && backend.effectEnabled(f.effect, true);
    case "effectMotion":
        return String(backend.effectOption(f.effect, "KineaMotion", true)) === "true";
    }
    return false;
}

function setOn(backend, f, on) {
    switch (f.kind) {
    case "feature":
        backend.setFeature(f.key, on, f.defaultOn !== false);
        break;
    case "popupSlide":
        // Both together: the popups' slide request (QML) and Kinea's effect.
        backend.setFeature(f.key, on);
        backend.setEffectEnabled(f.effect, on, true);
        break;
    case "effectMotion":
        backend.setEffectOption(f.effect, "KineaMotion", on, true);
        break;
    }
}

// Options of KWin effects live in kwinrc, those of Plasma features in kinearc.
function optionValue(backend, f, o) {
    if (f.kind === "feature") {
        return backend.featureOption(o.key, o.defaultValue);
    }
    return backend.effectOption(f.effect, o.key, o.defaultValue);
}

function setOptionValue(backend, f, o, value) {
    if (f.kind === "feature") {
        backend.setFeatureOption(o.key, value, o.defaultValue);
        return;
    }
    backend.setEffectOption(f.effect, o.key, value, o.defaultValue);
}

// What a preset turns on; options keep their values, except that
// "everything" also puts them back to their defaults.
function presetIncludes(presetId, f) {
    switch (presetId) {
    case "everything":
        return true;
    case "fixesOnly":
        return !!f.fix;
    }
    return false;
}

function applyPreset(backend, presetId) {
    for (const f of availableFeatures(backend).filter(f => !isOptIn(f))) {
        setOn(backend, f, presetIncludes(presetId, f));
        if (presetId === "everything") {
            for (const o of (f.options || [])) {
                setOptionValue(backend, f, o, o.defaultValue);
            }
        }
    }
}

// The preset the current settings match, or "" (custom).
function currentPreset(backend) {
    for (const p of presets) {
        if (availableFeatures(backend).every(f => isOptIn(f) || isOn(backend, f) === presetIncludes(p.id, f))) {
            return p.id;
        }
    }
    return "";
}
