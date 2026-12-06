/*
    SPDX-FileCopyrightText: 2026 Kinea contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "popups.h"

#include <Plasma/Applet>
#include <Plasma/Containment>
#include <Plasma/Corona>

#include <QPointer>
#include <QRect>
#include <QWindow>

namespace
{
const char s_property[] = "restrictedPopupGeometry";

// The containment that knows the screen: the system tray is a containment
// of its own inside a panel's applet, with no screen; use the panel's.
Plasma::Containment *screenContainment(Plasma::Applet *applet)
{
    Plasma::Containment *containment = applet ? applet->containment() : nullptr;
    for (int depth = 0; containment && containment->screen() < 0 && depth < 4; ++depth) {
        auto *parentApplet = qobject_cast<Plasma::Applet *>(containment->parent());
        Plasma::Containment *outer = parentApplet ? parentApplet->containment() : nullptr;
        if (!outer || outer == containment) {
            break;
        }
        containment = outer;
    }
    return containment;
}

// Lives as a child of the popup: one per popup, follows its applet's
// containment (screen) and the corona's available areas.
class PanelAvoider : public QObject
{
public:
    PanelAvoider(QWindow *popup, Plasma::Applet *applet)
        : QObject(popup)
        , m_popup(popup)
        , m_applet(applet)
    {
        setObjectName(QStringLiteral("kineaPanelAvoider"));
        connect(applet, &Plasma::Applet::containmentChanged, this, &PanelAvoider::track);
        track();
    }

    void setEnabled(bool enabled)
    {
        m_enabled = enabled;
        update();
    }

private:
    void track()
    {
        for (const auto &c : std::as_const(m_connections)) {
            disconnect(c);
        }
        m_connections.clear();
        if (!m_applet) {
            return;
        }
        if (Plasma::Containment *containment = screenContainment(m_applet)) {
            m_connections << connect(containment, &Plasma::Containment::screenChanged, this, &PanelAvoider::update);
            m_connections << connect(containment, &Plasma::Containment::locationChanged, this, &PanelAvoider::update);
            if (Plasma::Corona *corona = containment->corona()) {
                m_connections << connect(corona, &Plasma::Corona::availableScreenRectChanged, this, &PanelAvoider::update);
            }
        }
        update();
    }

    void update()
    {
        if (!m_popup) {
            return;
        }
        QVariant area;
        Plasma::Containment *containment = screenContainment(m_applet);
        Plasma::Corona *corona = containment ? containment->corona() : nullptr;
        if (m_enabled && corona && containment->screen() >= 0) {
            QRect rect = corona->availableScreenRect(containment->screen());
            const QRect screen = corona->screenGeometry(containment->screen());
            // The available area leaves out each panel's whole floating
            // thickness, its floating gaps included, even while the panel
            // is not floating (a window touches it). Kept on the popup's own
            // panel side too, it pushes that panel's popups away from it by
            // the gaps. Plasma already keeps the popup clear of its own
            // panel; only the other panels need the area.
            switch (containment->location()) {
            case Plasma::Types::TopEdge:
                rect.setTop(screen.top());
                break;
            case Plasma::Types::BottomEdge:
                rect.setBottom(screen.bottom());
                break;
            case Plasma::Types::LeftEdge:
                rect.setLeft(screen.left());
                break;
            case Plasma::Types::RightEdge:
                rect.setRight(screen.right());
                break;
            default:
                break;
            }
            if (rect.isValid()) {
                area = rect;
            }
        }
        m_popup->setProperty(s_property, area);
    }

    QPointer<QWindow> m_popup;
    QPointer<Plasma::Applet> m_applet;
    QList<QMetaObject::Connection> m_connections;
    bool m_enabled = false;
};
}

void KineaPopups::avoidPanels(QWindow *popup, QObject *applet, bool enabled)
{
    auto *plasmaApplet = qobject_cast<Plasma::Applet *>(applet);
    if (!popup || !plasmaApplet) {
        return;
    }
    // PanelAvoider has no Q_OBJECT: find it by name.
    auto *avoider = static_cast<PanelAvoider *>(popup->findChild<QObject *>(QStringLiteral("kineaPanelAvoider"), Qt::FindDirectChildrenOnly));
    if (!avoider) {
        avoider = new PanelAvoider(popup, plasmaApplet);
    }
    avoider->setEnabled(enabled);
}
