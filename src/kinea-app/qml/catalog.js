// SPDX-FileCopyrightText: 2026 Kinea contributors
// SPDX-License-Identifier: GPL-2.0-or-later
//
// Every Kinea setting the app shows (docs/patch-map.md has the patches behind
// each). Kinds:
// - "feature": kinearc [Features] <key>, default true (or defaultOn).
// Categories with optIn are off by default and left alone by the presets.
// A category's note is shown above its settings.
// - "popupSlide": kinearc PopupSlide plus the kinea_popupslide effect
//   (kwinrc [Plugins]); they must switch together (QML asks KWin for its stock
//   slide when off, and Kinea's effect must not slide the popups as well).
// - "effectMotion": a KWin effect's KineaMotion option (false = stock).
// Options (shown while their feature is on) are kwinrc [Effect-<effect>] keys.
// Texts are user-facing; keep them in line with the Kinea docs.

.pragma library

var categories = [
    {
        id: "fixes",
        title: "Fixes and performance",
        description: "Popups that respond instantly, smoother panels and bug fixes.",
    },
    {
        id: "feedback",
        title: "Feedback",
        description: "Buttons, icons and widgets react when you hover or press them.",
    },
    {
        id: "motion",
        title: "Motion",
        description: "How popups, apps in the task manager and windows move.",
    },
    {
        id: "visual",
        title: "Visual tweaks",
        description: "Small changes to how things look.",
    },
    {
        id: "behaviour",
        title: "Behaviour",
        description: "Optional changes to how Plasma behaves. These stay off unless you turn them on.",
        optIn: true,
    },
    {
        id: "experimental",
        title: "Experimental",
        description: "Larger changes that are still being worked on. These stay off unless you turn them on.",
        optIn: true,
        note: {
            title: "Still being worked on",
            text: "These change larger parts of Plasma. They may change or be removed in a later version, and they stay off unless you turn them on.",
        },
    },
];

var features = [
    // Fixes and performance
    {
        id: "instantPopups", category: "fixes", kind: "feature", key: "InstantPopups",
        title: "Instant popups",
        description: "A popup's frame appears the moment you click; its content fades in as soon as it's ready.",
    },
    {
        id: "fasterPopupClosing", category: "fixes", kind: "feature", key: "FasterPopupClosing",
        title: "Faster popup closing",
        description: "Panel popups such as the calendar close without a short freeze.",
    },
    {
        id: "calendarKeepsPlace", category: "fixes", kind: "feature", key: "CalendarKeepsPlace",
        title: "Calendar keeps its place",
        description: "The clock's calendar only jumps back to today when you moved away from it.",
    },
    {
        id: "minimizeTargets", category: "fixes", kind: "feature", key: "MinimizeTargets",
        title: "Reliable minimize animation",
        description: "Windows always minimize into their icon, also with a task manager on each screen, instead of sometimes vanishing at once.",
    },
    {
        id: "popupsAvoidPanels", category: "fixes", kind: "feature", key: "PopupsAvoidPanels",
        title: "Popups avoid all panels",
        description: "Widget popups stay clear of every panel on the screen, not only the one they open from.",
    },
    {
        id: "fewerRedraws", category: "fixes", kind: "feature", key: "FewerRedraws",
        title: "Fewer redraws",
        description: "Plasma reuses drawn backgrounds and frames instead of drawing them again.",
    },
    {
        id: "deferThemeCacheSaves", category: "fixes", kind: "feature", key: "DeferThemeCacheSaves",
        title: "No stutter from saving the theme cache",
        description: "Plasma saves its drawing cache while you're not interacting, instead of during animations.",
    },
    {
        id: "floatingTooltips", category: "fixes", kind: "feature", key: "FloatingTooltips",
        title: "Floating tooltips",
        description: "On a floating panel, tooltips keep the same gap to the panel as popups do.",
    },
    {
        id: "sidePanelTooltips", category: "fixes", kind: "feature", key: "SidePanelTooltips",
        title: "Tooltips line up with side panels",
        description: "On a panel at the side of the screen next to a full-width top or bottom panel, tooltips line up with their icon instead of sitting too high or too low.",
    },
    {
        id: "smoothPanelResizing", category: "fixes", kind: "feature", key: "SmoothPanelResizing",
        title: "Smooth panel resizing",
        description: "Panels that fit their content change length smoothly. A thin invisible strip just past the ends of such a panel doesn't pass clicks through.",
    },

    // Feedback
    {
        id: "taskPressShrink", category: "feedback", kind: "feature", key: "TaskPressShrink",
        title: "Press feedback on task icons",
        description: "Task manager icons shrink slightly while pressed.",
    },
    {
        id: "panelButtonFeedback", category: "feedback", kind: "feature", key: "PanelButtonFeedback",
        title: "Panel button feedback",
        description: "Panel buttons such as the application menu and the clock light up on hover and shrink slightly while pressed.",
    },
    {
        id: "trayFeedback", category: "feedback", kind: "feature", key: "TrayFeedback",
        title: "System tray feedback",
        description: "Tray icons light up on hover; the arrow reacts when pressed.",
    },
    {
        id: "taskStateFades", category: "feedback", kind: "feature", key: "TaskStateFades",
        title: "Smooth task states",
        description: "Task backgrounds fade between active, minimized, attention and hover.",
    },
    {
        id: "launchPulse", category: "feedback", kind: "feature", key: "LaunchPulse",
        title: "Launch pulse",
        description: "An app that's starting pulses in the task manager instead of showing a spinner.",
    },

    // Motion
    {
        id: "popupSlide", category: "motion", kind: "popupSlide", key: "PopupSlide", effect: "kinea_popupslide",
        title: "Popup slide",
        description: "Panel popups slide in with a smooth curve and no fade.",
        options: [
            {
                type: "choice", key: "Distance", defaultValue: "Panel",
                title: "Slide in from",
                values: [
                    { value: "Panel", label: "Just beyond the panel" },
                    { value: "ScreenEdge", label: "The screen edge" },
                ],
            },
        ],
    },
    {
        id: "menuFade", category: "motion", kind: "effectMotion", effect: "fadingpopups",
        title: "Menu fade",
        description: "Menus and tooltips fade in smoothly instead of evenly.",
    },
    {
        id: "taskOpenClose", category: "motion", kind: "feature", key: "TaskOpenClose",
        title: "Apps slide into the task manager",
        description: "When an app that isn't pinned opens, its place in the task manager opens up and its icon slides in; closing reverses it.",
        recommends: "smoothPanelResizing",
    },
    {
        id: "minimizeRestore", category: "motion", kind: "effectMotion", effect: "squash",
        title: "Minimize and restore",
        description: "Windows shrink toward their task manager icon and come back with a smooth curve.",
        options: [
            { type: "switch", key: "RestoreOvershoot", defaultValue: false, title: "Small bounce when restoring" },
        ],
    },
    {
        id: "maximize", category: "motion", kind: "effectMotion", effect: "maximize",
        title: "Maximize",
        description: "Windows stretch to their new size with a smooth curve.",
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

    // Visual tweaks
    {
        id: "hideOpenPopupLine", category: "visual", kind: "feature", key: "HideOpenPopupLine",
        title: "No open-popup line",
        description: "While a widget's popup is open, its button is marked by its background only, without the Plasma style's line.",
    },

    // Behaviour (opt-in)
    {
        id: "restoreOnClickedScreen", category: "behaviour", kind: "feature", key: "RestoreOnClickedScreen", defaultOn: false,
        title: "Restore on the clicked screen",
        description: "With a panel on each screen, clicking a minimized app brings it to the screen you clicked on, instead of the one it was minimized on.",
    },

    // Experimental (opt-in)
    {
        id: "editModeSidebar", category: "experimental", kind: "feature", key: "EditModeSidebar", defaultOn: false,
        title: "Edit mode: widgets sidebar",
        description: "\"Add or Manage Widgets\" opens a sidebar that slides in together with the desktop, instead of a separate window. It opens without a delay and moves smoothly.",
    },
    {
        id: "editModePanelSettings", category: "experimental", kind: "feature", key: "EditModePanelSettings", defaultOn: false,
        title: "Edit mode: panel settings in the desktop",
        description: "A panel's settings slide out from behind the panel together with the desktop, instead of opening in a separate window, and move smoothly.",
    },
    {
        id: "smoothIconSizes", category: "experimental", kind: "feature", key: "SmoothIconSizes", defaultOn: false,
        title: "Smooth icon sizes",
        description: "Task manager icons grow and shrink with the panel's height, instead of jumping between a few fixed sizes. Every icon is scaled the same way, so it looks as its designer made it.",
        options: [
            {
                type: "choice", key: "SmoothIconSizeFactor", defaultValue: 1.0,
                title: "Icon size",
                values: [
                    { value: 0.8, label: "80%" },
                    { value: 0.85, label: "85%" },
                    { value: 0.9, label: "90%" },
                    { value: 0.95, label: "95%" },
                    { value: 1.0, label: "100% (fills the task button)" },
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

function isOptIn(f) {
    return categories.some(c => c.id === f.category && c.optIn);
}

function featuresIn(category) {
    return features.filter(f => f.category === category);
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
        return f.category === "fixes";
    }
    return false;
}

function applyPreset(backend, presetId) {
    for (const f of features.filter(f => !isOptIn(f))) {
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
        if (features.every(f => isOptIn(f) || isOn(backend, f) === presetIncludes(p.id, f))) {
            return p.id;
        }
    }
    return "";
}
