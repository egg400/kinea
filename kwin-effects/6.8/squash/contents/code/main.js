/*
    KWin - the KDE window manager
    This file is part of the KDE project.

    SPDX-FileCopyrightText: 2018 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-FileCopyrightText: 2026 Kinea contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Kinea: minimize/restore based on KWin's Squash effect.
//
// The window travels between its place and its task manager icon with
// OutQuint (a quick start and a long, soft stop), keeping its proportions,
// and fades out on the way there (minimize) or in on the way back (restore).
// Optionally (RestoreOvershoot), a restored window carries on slightly past
// its place and settles back (see config).
//
// There is also code for "bubble" deformations (thinner while travelling, a
// squish before leaving, a wobble when landing), switched off with
// config.deform: KWin centres each Size/Scale animation on its own, so
// overlapping ones make the window drift off-centre during the travel. They
// are KWin Scale animations that multiply with the travel's Size animation;
// their SineCurve bumps start and end at 1, so nothing needs to be cleaned up.
//
// KWin pitfall: an animation with both a "delay" and an explicit "from" is held
// at "from" during the delay, but its clock already runs (AnimationEffect::
// prePaintWindow advances waitAtSource animations). When the delay ends it
// jumps to wherever its clock is, or it is already over. So delayed animations
// here never get a "from"; KWin's default start is the window's current state
// (Size: its real size, Scale/Opacity: 1, Translation: no offset).
//
// Second pitfall: KWin computes the area to repaint for a window's animations
// once, when they are created (AnimationEffect::updateLayerRepaints), and
// leaves out animations whose delay has not passed yet. A delayed animation
// that makes the window bigger therefore paints outside the repainted area and
// leaves stale strips mid-animation (a screenshot, which redraws everything,
// looks fine). Start such animations without a delay, e.g. from
// animationEnded. (animationEnded's animation id is always 0 for scripted
// effects.) The deformation bumps are delayed, which is one more reason they
// are off.
//
// Third pitfall: KWin removes every animation in the frame it ends in, and
// draws the window without it from then on. If the fade of a minimize ended
// before the travel, the window would show again at its icon, fully opaque,
// until the travel ended too. A delay and a shorter duration that add up to
// the travel's duration do not prevent that: a delay counts real time, a
// running animation counts painted frames (whole milliseconds, 16 at most per
// frame), so the two can end a frame or more apart. Therefore all parts of the
// minimize start together and take equally long, which makes KWin end them in
// the same frame; how the fade progresses is up to its curve alone (fadeOut).

const config = {
    // Bubble deformations (thinner while travelling, squish, wobble); off,
    // see the top of this file.
    deform: false,
    // restore: the travel back is split into two Translations that add up:
    // most of the distance with OutQuint over restoreDuration (fast grow and
    // arrival), and a small share with OutBack over settleDuration, which
    // carries the window slightly past its spot and lets it settle. OutBack
    // overshoots by ~10% of the distance it animates, so the share is chosen
    // to give about "overshoot" px.
    overshoot: 10,          // px past the landing spot
    settleDuration: 700,    // ms, the OutBack part (most of the animation's time)
    minimizeDuration: 340,  // ms, travel to the icon
    restoreDuration: 300,   // ms, grow and main travel back from the icon
    travelDelay: 50,        // ms, minimize: squish first, then leave (only with deform)
    smallestScale: 0.05,    // window size at the icon, relative...
    iconScale: 2.5,         // ...about this many icon widths wide
    thin: 0.12,             // how much thinner while travelling
    stretch: 0.06,          // how much longer while travelling
    wobble1: 0.05,          // first settle bump (wider)
    wobble2: 0.015,         // second settle bump (thinner)
};

// The window's task manager icon. A window without one (no task manager, or
// one that doesn't show it) shrinks toward its own centre, as in KWin 6.8's
// stock Squash.
function iconGeometry(window) {
    var iconRect = window.iconGeometry;
    if (iconRect.width != 0 && iconRect.height != 0) {
        return iconRect;
    }
    var windowRect = window.geometry;
    return {
        x: windowRect.x + windowRect.width / 2,
        y: windowRect.y + windowRect.height / 2,
        width: 0,
        height: 0
    };
}

// KWin's stock Squash (6.8.4), used when KineaMotion is off (see loadConfig).
var stockSquash = {
    duration: animationTime(250),
    minimize: function (window) {
        window.setData(Effect.WindowForceBlurRole, true);
        var iconRect = iconGeometry(window);
        if (window.unminimizeAnimation) {
            if (redirect(window.unminimizeAnimation, Effect.Backward)) {
                return;
            }
            cancel(window.unminimizeAnimation);
            delete window.unminimizeAnimation;
        }
        if (window.minimizeAnimation) {
            if (redirect(window.minimizeAnimation, Effect.Forward)) {
                return;
            }
            cancel(window.minimizeAnimation);
        }
        var windowRect = window.geometry;
        window.minimizeAnimation = animate({
            window: window,
            curve: QEasingCurve.InCubic,
            duration: stockSquash.duration,
            keepAlive: false,
            animations: [
                {
                    type: Effect.Size,
                    from: { value1: windowRect.width, value2: windowRect.height },
                    to: { value1: iconRect.width, value2: iconRect.height }
                },
                {
                    type: Effect.Translation,
                    from: { value1: 0.0, value2: 0.0 },
                    to: {
                        value1: iconRect.x - windowRect.x - (windowRect.width - iconRect.width) / 2,
                        value2: iconRect.y - windowRect.y - (windowRect.height - iconRect.height) / 2,
                    }
                },
                { type: Effect.Opacity, from: 1.0, to: 0.0 }
            ]
        });
    },
    unminimize: function (window) {
        window.setData(Effect.WindowForceBlurRole, true);
        var iconRect = iconGeometry(window);
        if (window.minimizeAnimation) {
            if (redirect(window.minimizeAnimation, Effect.Backward)) {
                return;
            }
            cancel(window.minimizeAnimation);
            delete window.minimizeAnimation;
        }
        if (window.unminimizeAnimation) {
            if (redirect(window.unminimizeAnimation, Effect.Forward)) {
                return;
            }
            cancel(window.unminimizeAnimation);
        }
        var windowRect = window.geometry;
        window.unminimizeAnimation = animate({
            window: window,
            curve: QEasingCurve.OutCubic,
            duration: stockSquash.duration,
            keepAlive: false,
            animations: [
                {
                    type: Effect.Size,
                    from: { value1: iconRect.width, value2: iconRect.height },
                    to: { value1: windowRect.width, value2: windowRect.height }
                },
                {
                    type: Effect.Translation,
                    from: {
                        value1: iconRect.x - windowRect.x - (windowRect.width - iconRect.width) / 2,
                        value2: iconRect.y - windowRect.y - (windowRect.height - iconRect.height) / 2,
                    },
                    to: { value1: 0.0, value2: 0.0 }
                },
                { type: Effect.Opacity, from: 0.0, to: 1.0 }
            ]
        });
    },
};

var squashEffect = {
    loadConfig: function () {
        // Options (kwinrc, group [Effect-squash], schema in contents/config/main.xml):
        // KineaMotion (default true; false = stock Squash above),
        // RestoreOvershoot (default false: land on the OutQuint travel alone).
        squashEffect.kineaMotion = effect.readConfig("KineaMotion", true);
        squashEffect.restoreOvershoot = effect.readConfig("RestoreOvershoot", false);
        stockSquash.duration = animationTime(250);
        squashEffect.minimizeDuration = animationTime(config.minimizeDuration);
        squashEffect.restoreDuration = animationTime(config.restoreDuration);
        squashEffect.settleDuration = animationTime(config.settleDuration);
        squashEffect.travelDelay = config.deform ? animationTime(config.travelDelay) : 0;
    },

    // Thin/long while travelling, with the long side along the direction of
    // travel (sideways for left/right panels).
    deform: function (vertical, across, along) {
        return vertical
            ? { value1: 1 - across, value2: 1 + along }
            : { value1: 1 + along, value2: 1 - across };
    },

    // A Scale bump that starts and ends at 1 (SineCurve), peaking at "to".
    bump: function (to, duration, delay) {
        return {
            type: Effect.Scale,
            curve: QEasingCurve.SineCurve,
            // no "from": defaults to 1, and keeps "delay" working (see top)
            to: to,
            duration: duration,
            delay: delay,
        };
    },

    // The deformation bumps, or none when deformations are off.
    bumps: function (list) {
        return config.deform ? list : [];
    },

    // The fade on the way to the icon: InOutSine three times, which KWin
    // multiplies. The window is still nearly opaque at 10% of the time, half
    // faded at 30% and practically gone at 70%. "duration" and "delay" are
    // those of the travel, never others (third pitfall at the top).
    fadeOut: function (duration, delay) {
        const fade = {
            type: Effect.Opacity,
            curve: QEasingCurve.InOutSine,
            to: 0.0, // from: 1 (default)
            duration: duration,
            delay: delay,
        };
        return [fade, fade, fade];
    },

    // Geometry of the travel between the window and its icon.
    path: function (window) {
        const iconRect = iconGeometry(window);
        const windowRect = window.geometry;
        const scale = Math.min(1.0, Math.max(config.smallestScale,
            iconRect.width * config.iconScale / windowRect.width));
        // The small window at the icon is wider than the icon (iconScale);
        // centred on an icon near a screen edge it would stick out, onto the
        // next monitor if there is one. Keep it (with its stretch while
        // travelling) on the icon's screen: move its centre inward. Its path
        // then stays on that screen too (it only moves between two rects
        // inside it).
        let iconX = iconRect.x + iconRect.width / 2;
        let iconY = iconRect.y + iconRect.height / 2;
        const area = window.screen ? window.screen.geometry : null;
        if (area && iconX >= area.x && iconX < area.x + area.width
                && iconY >= area.y && iconY < area.y + area.height) {
            const grow = config.deform ? 1 + config.stretch : 1;
            const halfWidth = windowRect.width * scale * grow / 2;
            const halfHeight = windowRect.height * scale * grow / 2;
            if (2 * halfWidth <= area.width) {
                iconX = Math.min(Math.max(iconX, area.x + halfWidth), area.x + area.width - halfWidth);
            }
            if (2 * halfHeight <= area.height) {
                iconY = Math.min(Math.max(iconY, area.y + halfHeight), area.y + area.height - halfHeight);
            }
        }
        const dx = iconX - (windowRect.x + windowRect.width / 2);
        const dy = iconY - (windowRect.y + windowRect.height / 2);
        return {
            windowRect: windowRect,
            dx: dx,
            dy: dy,
            small: { value1: windowRect.width * scale, value2: windowRect.height * scale },
            full: { value1: windowRect.width, value2: windowRect.height },
            vertical: Math.abs(dy) >= Math.abs(dx),
        };
    },

    stopRunning: function (window) {
        if (window.bubbleAnimations) {
            cancel(window.bubbleAnimations);
            delete window.bubbleAnimations;
        }
        delete window.runningParts;
    },

    slotWindowMinimized: function (window) {
        if (effects.hasActiveFullScreenEffect) {
            return;
        }
        const p = squashEffect.path(window);
        squashEffect.stopRunning(window);
        window.setData(Effect.WindowForceBlurRole, true);

        const d = squashEffect.minimizeDuration;
        const delay = squashEffect.travelDelay;
        window.bubbleAnimations = [].concat(animate({
            window: window,
            keepAlive: false,
            animations: squashEffect.bumps([
                // squish wider for a moment before leaving
                squashEffect.bump(squashEffect.deform(p.vertical, -0.035, -0.025), delay * 2, 0),
                // thinner while travelling (most of the motion happens early)
                squashEffect.bump(squashEffect.deform(p.vertical, config.thin, config.stretch), d * 0.6, delay),
            ]).concat([
                {
                    type: Effect.Size,
                    curve: QEasingCurve.OutQuint,
                    to: p.small, // from: the window's real size (default)
                    duration: d,
                    delay: delay,
                },
                {
                    type: Effect.Translation,
                    curve: QEasingCurve.OutQuint,
                    to: { value1: p.dx, value2: p.dy }, // from: no offset (default)
                    duration: d,
                    delay: delay,
                },
            ], squashEffect.fadeOut(d, delay)),
        }));
        window.runningParts = window.bubbleAnimations.length;
    },

    slotWindowUnminimized: function (window) {
        if (effects.hasActiveFullScreenEffect) {
            return;
        }
        const p = squashEffect.path(window);
        squashEffect.stopRunning(window);
        window.setData(Effect.WindowForceBlurRole, true);

        const d = squashEffect.restoreDuration;
        const settle = d; // the fast part has arrived (used by the deformations)
        // Share of the travel done by the OutBack part: OutBack overshoots by
        // ~10% of its distance, so this gives ~config.overshoot px past the spot.
        const dist = Math.hypot(p.dx, p.dy);
        const k = squashEffect.restoreOvershoot && dist > 0 ? Math.min(1, config.overshoot / (0.1 * dist)) : 0;
        // Repaint area: KWin covers each Translation's start and end separately,
        // not their sum. The uncovered part of the start is at most k * dist
        // (= 10 * overshoot px when k < 1) along the path, where the window is
        // still small, so it stays inside the covered full-size rectangles.
        window.bubbleAnimations = [].concat(animate({
            window: window,
            animations: [
                {
                    type: Effect.Opacity,
                    curve: QEasingCurve.OutQuint,
                    from: 0.0,
                    to: 1.0,
                    duration: d * 0.6,
                },
                {
                    type: Effect.Size,
                    curve: QEasingCurve.OutQuint,
                    from: p.small,
                    to: p.full,
                    duration: d,
                },
                {
                    // most of the way back, fast
                    type: Effect.Translation,
                    curve: QEasingCurve.OutQuint,
                    from: { value1: p.dx * (1 - k), value2: p.dy * (1 - k) },
                    to: { value1: 0.0, value2: 0.0 },
                    duration: d,
                },
            ].concat(k > 0 ? [
                {
                    // the rest, slower, past the spot and back
                    type: Effect.Translation,
                    curve: QEasingCurve.OutBack,
                    from: { value1: p.dx * k, value2: p.dy * k },
                    to: { value1: 0.0, value2: 0.0 },
                    duration: squashEffect.settleDuration,
                },
            ] : []).concat(squashEffect.bumps([
                // thinner while travelling
                squashEffect.bump(squashEffect.deform(p.vertical, config.thin, config.stretch), d * 0.6, 0),
                // settle with a damped wobble: wider/shorter, then a little thinner
                squashEffect.bump(squashEffect.deform(p.vertical, -config.wobble1, -config.wobble1 * 0.7), animationTime(180), settle),
                squashEffect.bump(squashEffect.deform(p.vertical, config.wobble2, config.wobble2 * 0.7), animationTime(150), settle + animationTime(160)),
            ])),
        }));
        window.runningParts = window.bubbleAnimations.length;
    },

    slotWindowAdded: function (window) {
        window.minimizedChanged.connect(() => {
            if (!squashEffect.kineaMotion) {
                if (effects.hasActiveFullScreenEffect) {
                    return;
                }
                squashEffect.stopRunning(window);
                if (window.minimized) {
                    stockSquash.minimize(window);
                } else {
                    stockSquash.unminimize(window);
                }
                return;
            }
            if (window.minimized) {
                squashEffect.slotWindowMinimized(window);
            } else {
                squashEffect.slotWindowUnminimized(window);
            }
        });
    },

    // Called for every part of an animation that ends. KWin only blurs behind
    // a window that is still moving while the role is set, so the role stays
    // until the last part has ended: the fade of a restore is over well before
    // the window has arrived.
    restoreForceBlurState: function (window) {
        if (window.runningParts > 1) {
            window.runningParts--;
            return;
        }
        delete window.runningParts;
        window.setData(Effect.WindowForceBlurRole, null);
    },


    init: function () {
        squashEffect.loadConfig();
        effect.configChanged.connect(squashEffect.loadConfig);
        effect.animationEnded.connect(squashEffect.restoreForceBlurState);

        effects.windowAdded.connect(squashEffect.slotWindowAdded);
        for (const window of effects.stackingOrder) {
            squashEffect.slotWindowAdded(window);
        }
    }
};

squashEffect.init();
// Kinea: marker so the journal shows this copy replaced the stock effect.
console.warn("kinea: squash effect loaded (KineaMotion=" + squashEffect.kineaMotion + ", RestoreOvershoot=" + squashEffect.restoreOvershoot + ")");
