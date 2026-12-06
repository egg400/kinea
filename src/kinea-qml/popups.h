/*
    SPDX-FileCopyrightText: 2026 Kinea contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include <QObject>
#include <QQmlEngine>

#include <QWindow>

/*
 * Popup placement helpers for the patched Plasma QML:
 *
 *     import org.eggnos.kinea as Kinea
 *     Kinea.Popups.avoidPanels(popupWindow, Plasmoid, enabled)
 *
 * Plasma keeps an applet popup within its screen and clear of the panel it
 * opens from, but lets it cover the other panels. Its placement code
 * (PlasmaQuick's TransientPlacementHelper) takes the window property
 * "restrictedPopupGeometry" as the area to stay in instead of the screen,
 * as the panel settings window uses it; avoidPanels sets it to the screen's
 * available area (the screen without its panels; auto-hide panels are not
 * counted), except on the side of the popup's own panel, and keeps it up to
 * date. With enabled false the property is removed: stock placement.
 */
class KineaPopups : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Popups)
    QML_SINGLETON

public:
    using QObject::QObject;

    Q_INVOKABLE void avoidPanels(QWindow *popup, QObject *applet, bool enabled);
};
