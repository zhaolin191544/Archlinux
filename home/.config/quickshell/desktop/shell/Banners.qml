// One surface per banner, because the glass takes the shape of its surface.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland

Scope {
    id: root

    property var heights: ({})

    Variants {
        model: Notifications.banners

        PanelWindow {
            id: banner

            required property var modelData
            readonly property int place: Notifications.banners.indexOf(modelData)

            WlrLayershell.namespace: "shell-notification"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusiveZone: 0
            anchors { top: true; right: true }
            margins {
                top: 8 + Notifications.banners.slice(0, Math.max(0, place)).reduce((sum, item) => sum + (root.heights[item.id] ?? 0) + 8, 0)
                right: 10
            }
            color: "transparent"
            implicitWidth: 372
            implicitHeight: card.implicitHeight
            onImplicitHeightChanged: root.heights = Object.assign({}, root.heights, { [modelData.id]: implicitHeight })
            Component.onCompleted: root.heights = Object.assign({}, root.heights, { [modelData.id]: implicitHeight })

            property real progress: 0
            Behavior on progress { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            onBackingWindowVisibleChanged: if (backingWindowVisible) progress = 1

            Rectangle {
                anchors.fill: parent
                radius: 20
                color: Theme.glass
                border { width: 1; color: Theme.line }
            }
            NotificationCard {
                id: card
                x: 28 * (1 - banner.progress)
                width: parent.width
                height: parent.height
                opacity: banner.progress
                item: banner.modelData
                now: new Date()
            }
            Timer {
                // Urgent ones wait for an answer; the pointer holds the others.
                running: banner.modelData?.urgency !== NotificationUrgency.Critical && !card.hovered
                interval: 5000
                onTriggered: Notifications.expire(banner.modelData)
            }
        }
    }
}
