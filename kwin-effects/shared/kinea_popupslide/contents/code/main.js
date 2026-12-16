/*
    Kinea: slide panel popups (applet popups: clock, tray, Kickoff, ...)
    in from under their panel and back out when they close, with a quintic
    curve that starts fast and ends slowly both ways (OutQuint) and no
    opacity change. On the way out the popup moves on the first frame after
    the click, and its slow end happens mostly hidden under the panel. (An
    ease-in curve for the way out, InQuint, left the popup standing still for
    ~100 ms after the click.) The part of the popup that is still beyond
    the panel's inner edge is clipped, so the popup comes out from under the
    panel.

    Options (kwinrc, group [Effect-kinea_popupslide]; applied on a KWin
    reconfigure of this effect):
    - Distance=Panel (default): from the panel the popup belongs to, starting
      just hidden behind the panel's inner edge (like Sliding Popups).
      Distance=ScreenEdge: from fully off screen beyond the nearest screen
      edge, so popups at a panel's ends may slide in from the side.

    A popup that has no panel next to it (Klipper's Meta+V popup at the
    pointer, a desktop widget's popup) does not slide: it grows from 0.8 of
    its size to full size while fading in, held at the pointer, and shrinks
    back toward the pointer while fading out.

    Replaces KWin's built-in Sliding Popups effect for these popups: the
    overlay's panel and system tray popups ask for no slide (AppletPopup
    "animated: false"), so Sliding Popups leaves them alone.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

var config = {
    // ms, scaled by the global animation speed
    duration: 300,
    // A dock counts as the popup's panel only this close to it (px); popups
    // sit right next to their panel (floating panels add a small margin).
    maxPanelGap: 48,
    // Popups without a panel: their size when they start (and end), and
    // their time, a share of the slide's.
    popScale: 0.8,
    popDuration: 0.8,
};

var popupSlideEffect = {
    loadConfig: function () {
        popupSlideEffect.duration = animationTime(config.duration);
        popupSlideEffect.fromScreenEdge = effect.readConfig("Distance", "Panel") === "ScreenEdge";
    },

    // Panels learned from popups opened with the pointer on their panel, by
    // the popup's geometry (an applet's popup opens at the same place each
    // time): a popup opened from the keyboard (Kickoff with Meta) at that
    // place uses the same panel.
    learnedPanels: {},

    // Distance=Panel: the panel the popup belongs to, and on which side of
    // the popup it is; null if there is none. Candidates are the visible
    // docks that overlap the popup along one axis with a gap across of at
    // most config.maxPanelGap. The gap may also be negative, by less than
    // half the dock's thickness: a floating panel that stops floating (a
    // window touches it) keeps its window, floating margins included, and
    // its popups then sit against the panel inside that margin. The line
    // the popup comes out from is then the popup's own edge, where the
    // visible panel starts. KWin doesn't know the popup's panel (no
    // transient parent), and in a corner where two panels meet (a top panel
    // and a left one, Kickoff at the top of the left one) both are next to
    // the popup, often with the same gap. So, in this order:
    // - the candidate under the pointer (the panel that was clicked);
    // - the panel learned for a popup at this place (see learnedPanels);
    // - the candidate with the smallest gap.
    adjacentPanel: function (window, geo) {
        const candidates = [];
        for (const w of effects.stackingOrder) {
            if (!w.dock || !w.visible || w === window) {
                continue;
            }
            const d = w.geometry;
            const overlapsX = d.x < geo.x + geo.width && d.x + d.width > geo.x;
            const overlapsY = d.y < geo.y + geo.height && d.y + d.height > geo.y;
            // How far the popup may reach into the dock: less than half
            // its thickness (its short side).
            const minGap = -Math.max(1, Math.floor(Math.min(d.width, d.height) / 2) - 1);
            const sides = [];
            if (overlapsX) {
                const gapB = d.y - (geo.y + geo.height);
                const gapT = geo.y - (d.y + d.height);
                sides.push({ edge: "bottom", gap: gapB, line: gapB < 0 ? geo.y + geo.height : d.y });
                sides.push({ edge: "top", gap: gapT, line: gapT < 0 ? geo.y : d.y + d.height });
            }
            if (overlapsY) {
                const gapR = d.x - (geo.x + geo.width);
                const gapL = geo.x - (d.x + d.width);
                sides.push({ edge: "right", gap: gapR, line: gapR < 0 ? geo.x + geo.width : d.x });
                sides.push({ edge: "left", gap: gapL, line: gapL < 0 ? geo.x : d.x + d.width });
            }
            let best = null;
            for (const s of sides) {
                if (s.gap >= minGap && s.gap <= config.maxPanelGap && (!best || s.gap < best.gap)) {
                    best = s;
                }
            }
            if (best) {
                candidates.push({ side: best, rect: d });
            }
        }
        if (candidates.length === 0) {
            return null;
        }

        const key = geo.x + "," + geo.y + "," + geo.width + "," + geo.height;
        const cursor = effects.cursorPos;
        for (const c of candidates) {
            const d = c.rect;
            if (cursor.x >= d.x && cursor.x < d.x + d.width && cursor.y >= d.y && cursor.y < d.y + d.height) {
                if (Object.keys(popupSlideEffect.learnedPanels).length >= 64) {
                    popupSlideEffect.learnedPanels = {};
                }
                popupSlideEffect.learnedPanels[key] = c.side;
                return c.side;
            }
        }

        const learned = popupSlideEffect.learnedPanels[key];
        if (learned) {
            for (const c of candidates) {
                if (c.side.edge === learned.edge && c.side.line === learned.line) {
                    return c.side;
                }
            }
        }

        let best = candidates[0].side;
        for (const c of candidates) {
            if (c.side.gap < best.gap) {
                best = c.side;
            }
        }
        return best;
    },

    // The screen edge the popup belongs to (the one it is nearest to), how far
    // it travels to start fully off screen beyond that edge, and how the
    // clip trims the part beyond the panel's inner edge.
    path: function (window) {
        const output = window.screen;
        if (!output) {
            return null;
        }
        const screen = output.geometry;
        const geo = window.geometry;
        const exp = window.expandedGeometry;
        if (geo.width <= 0 || geo.height <= 0 || exp.width <= 0 || exp.height <= 0) {
            return null;
        }

        // The panel found when the popup opened is kept for its close: a
        // panel that hides itself (auto-hide, dodge windows) may already be
        // gone when the popup closes, and the popup would slide toward
        // another panel or edge.
        let panel = null;
        if (!popupSlideEffect.fromScreenEdge) {
            panel = window.popupSlidePanel || popupSlideEffect.adjacentPanel(window, geo);
            window.popupSlidePanel = panel;
        }

        const dist = {
            top: geo.y - screen.y,
            bottom: (screen.y + screen.height) - (geo.y + geo.height),
            left: geo.x - screen.x,
            right: (screen.x + screen.width) - (geo.x + geo.width),
        };
        let edge = "bottom";
        for (const e of ["top", "left", "right"]) {
            if (dist[e] < dist[edge]) {
                edge = e;
            }
        }
        if (panel) {
            edge = panel.edge;
        }
        const horizontal = edge == "left" || edge == "right";

        // The panel between the popup and that screen edge: the nearest dock
        // on that side that overlaps the popup along the edge. Its inner edge
        // is where the popup comes out from. Without one, the screen edge.
        let line;
        switch (edge) {
        case "bottom": line = screen.y + screen.height; break;
        case "top": line = screen.y; break;
        case "right": line = screen.x + screen.width; break;
        case "left": line = screen.x; break;
        }
        for (const w of (panel ? [] : effects.stackingOrder)) {
            if (!w.dock || !w.visible || w === window) {
                continue;
            }
            const d = w.geometry;
            const overlaps = horizontal
                ? (d.y < geo.y + geo.height && d.y + d.height > geo.y)
                : (d.x < geo.x + geo.width && d.x + d.width > geo.x);
            if (!overlaps) {
                continue;
            }
            switch (edge) {
            case "bottom":
                if (d.y >= geo.y + geo.height - 1 && d.y < line) line = d.y;
                break;
            case "top":
                if (d.y + d.height <= geo.y + 1 && d.y + d.height > line) line = d.y + d.height;
                break;
            case "right":
                if (d.x >= geo.x + geo.width - 1 && d.x < line) line = d.x;
                break;
            case "left":
                if (d.x + d.width <= geo.x + 1 && d.x + d.width > line) line = d.x + d.width;
                break;
            }
        }

        if (panel) {
            line = panel.line;
        }

        // Start offset (ScreenEdge: the whole expanded geometry, shadows
        // included, beyond the screen edge; Panel: just beyond the panel's
        // inner edge, so all of it starts clipped) and the clip: the expanded geometry, cut
        // where it reaches past the panel's inner edge. The clip stays where
        // the popup ends up, so only the part that has come out is drawn.
        let offset;
        let cut;
        let anchor;
        switch (edge) {
        case "bottom":
            offset = { value1: 0, value2: (panel ? line : screen.y + screen.height) - exp.y };
            cut = Math.max(0, (exp.y + exp.height) - line);
            anchor = Effect.Top;
            break;
        case "top":
            offset = { value1: 0, value2: (panel ? line : screen.y) - (exp.y + exp.height) };
            cut = Math.max(0, line - exp.y);
            anchor = Effect.Bottom;
            break;
        case "right":
            offset = { value1: (panel ? line : screen.x + screen.width) - exp.x, value2: 0 };
            cut = Math.max(0, (exp.x + exp.width) - line);
            anchor = Effect.Left;
            break;
        case "left":
            offset = { value1: (panel ? line : screen.x) - (exp.x + exp.width), value2: 0 };
            cut = Math.max(0, line - exp.x);
            anchor = Effect.Right;
            break;
        }
        const size = horizontal ? exp.width : exp.height;
        const ratio = Math.max(0.01, Math.min(1, (size - cut) / size));
        const clip = horizontal ? { value1: ratio, value2: 1 } : { value1: 1, value2: ratio };
        return { offset: offset, clip: clip, anchor: anchor };
    },

    slide: function (window, opening) {
        const p = popupSlideEffect.path(window);
        if (!p) {
            return null;
        }
        const zero = { value1: 0, value2: 0 };
        // KWin's blur (and background contrast) skips windows that an effect
        // moves, unless the effect asks for it; cleared in animationEnded.
        window.setData(Effect.WindowForceBlurRole, true);
        window.setData(Effect.WindowForceBackgroundContrastRole, true);
        return animate({
            window: window,
            duration: popupSlideEffect.duration,
            animations: [{
                type: Effect.Translation,
                from: opening ? p.offset : zero,
                to: opening ? zero : p.offset,
                curve: QEasingCurve.OutQuint,
            }, {
                type: Effect.Clip,
                from: p.clip,
                to: p.clip,
                sourceAnchor: p.anchor,
                targetAnchor: p.anchor,
                curve: QEasingCurve.Linear,
            }],
        });
    },

    // A popup without a panel: grows from the pointer (opening) or shrinks
    // into it (closing), fading. The point under the pointer (within the
    // popup) stays where it is: KWin scales a window about its center, so
    // the window also moves by that point's distance from the center times
    // the scale change; both follow the same curve, so the point holds.
    pop: function (window, opening) {
        const geo = window.geometry;
        if (geo.width <= 0 || geo.height <= 0) {
            return null;
        }
        const cursor = effects.cursorPos;
        const px = Math.max(geo.x, Math.min(geo.x + geo.width, cursor.x));
        const py = Math.max(geo.y, Math.min(geo.y + geo.height, cursor.y));
        const s = config.popScale;
        const small = { value1: s, value2: s };
        const full = { value1: 1, value2: 1 };
        const zero = { value1: 0, value2: 0 };
        const shift = {
            value1: (px - (geo.x + geo.width / 2)) * (1 - s),
            value2: (py - (geo.y + geo.height / 2)) * (1 - s),
        };
        window.setData(Effect.WindowForceBlurRole, true);
        window.setData(Effect.WindowForceBackgroundContrastRole, true);
        const fade = {
            type: Effect.Opacity,
            from: opening ? 0 : 1,
            to: opening ? 1 : 0,
            curve: opening ? QEasingCurve.OutCubic : QEasingCurve.OutQuint,
        };
        // Closing, the popup is gone while the shrink still shows: two fades,
        // which KWin multiplies, so the opacity is (1 - t)^10 (about 0.11 at
        // a fifth of the time, 0.03 at 30 %). A shorter fade can't be used:
        // a finished part of the animation stops applying (scripts can't keep
        // it at its target), so the popup would show again.
        const fades = opening ? [fade] : [fade, Object.assign({}, fade)];
        return animate({
            window: window,
            duration: Math.round(popupSlideEffect.duration * config.popDuration),
            animations: [{
                type: Effect.Scale,
                from: opening ? small : full,
                to: opening ? full : small,
                curve: QEasingCurve.OutQuint,
            }, {
                type: Effect.Translation,
                from: opening ? shift : zero,
                to: opening ? zero : shift,
                curve: QEasingCurve.OutQuint,
            }].concat(fades),
        });
    },

    // Slides the popup, or pops a popup that has no panel next to it.
    animatePopup: function (window, opening) {
        return window.popupSlideFloating ? popupSlideEffect.pop(window, opening) : popupSlideEffect.slide(window, opening);
    },

    slotWindowAdded: function (window) {
        if (effects.hasActiveFullScreenEffect || !window.appletPopup || !window.visible) {
            return;
        }
        if (!effect.grab(window, Effect.WindowAddedGrabRole)) {
            return;
        }
        delete window.popupSlidePanel;
        // Decided when it opens, kept for its close.
        window.popupSlideFloating = !popupSlideEffect.adjacentPanel(window, window.geometry);
        window.popupSlideIn = popupSlideEffect.animatePopup(window, true);
    },

    slotWindowClosed: function (window) {
        if (effects.hasActiveFullScreenEffect || !window.appletPopup) {
            return;
        }
        if (!window.visible || window.skipsCloseAnimation) {
            return;
        }
        if (!effect.grab(window, Effect.WindowClosedGrabRole)) {
            return;
        }
        if (window.popupSlideIn) {
            cancel(window.popupSlideIn);
            delete window.popupSlideIn;
        }
        window.popupSlideOut = popupSlideEffect.animatePopup(window, false);
    },

    slotWindowDataChanged: function (window, role) {
        if (role == Effect.WindowAddedGrabRole) {
            if (window.popupSlideIn && effect.isGrabbed(window, role)) {
                cancel(window.popupSlideIn);
                delete window.popupSlideIn;
            }
        } else if (role == Effect.WindowClosedGrabRole) {
            if (window.popupSlideOut && effect.isGrabbed(window, role)) {
                cancel(window.popupSlideOut);
                delete window.popupSlideOut;
            }
        }
    },

    restoreForceBlurState: function (window) {
        window.setData(Effect.WindowForceBlurRole, null);
        window.setData(Effect.WindowForceBackgroundContrastRole, null);
    },

    init: function () {
        popupSlideEffect.loadConfig();
        effect.animationEnded.connect(popupSlideEffect.restoreForceBlurState);
        effect.configChanged.connect(popupSlideEffect.loadConfig);
        effects.windowAdded.connect(popupSlideEffect.slotWindowAdded);
        effects.windowClosed.connect(popupSlideEffect.slotWindowClosed);
        effects.windowDataChanged.connect(popupSlideEffect.slotWindowDataChanged);
    },
};

popupSlideEffect.init();
// Kinea: marker so the journal shows this effect was loaded.
console.warn("kinea: popup slide effect loaded (Distance=" + (popupSlideEffect.fromScreenEdge ? "ScreenEdge" : "Panel") + ")");
