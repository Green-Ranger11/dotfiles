import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import ".."

// Workspace strip. A highlight slides to the active workspace and stretches
// on the way (leading edge fast, trailing edge slow), dots under each number
// count its windows. Per bar: the highlight follows THIS monitor's workspace,
// bright when the monitor has focus, dim when it doesn't.
Item {
    id: root
    // The bar's screen (shell.qml), so each monitor tracks its own workspace.
    property var screen: null

    readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property int activeId: monitor?.activeWorkspace?.id ?? Hyprland.focusedWorkspace?.id ?? 1
    readonly property bool monitorFocused: !monitor || Hyprland.focusedMonitor === monitor
    // Always 1-5 (persistent, as in waybar), more if they exist.
    readonly property int count: Math.max(5, ...Hyprland.workspaces.values.filter(w => w.id > 0).map(w => w.id))

    readonly property int cell: 30
    Layout.fillHeight: true
    implicitWidth: count * cell

    // ---- sliding highlight -------------------------------------------------
    readonly property real targetL: (activeId - 1) * cell
    readonly property real targetR: activeId * cell
    property real edgeL: targetL
    property real edgeR: targetR
    // Moving right: right edge leads, left edge trails (and vice versa).
    readonly property bool goingRight: targetL > edgeL
    Behavior on edgeL { NumberAnimation { duration: root.goingRight ? 340 : 170; easing.type: Easing.OutCubic } }
    Behavior on edgeR { NumberAnimation { duration: root.goingRight ? 170 : 340; easing.type: Easing.OutCubic } }

    Rectangle {
        x: root.edgeL + 3
        width: Math.max(0, root.edgeR - root.edgeL - 6)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        radius: Theme.radius
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, root.monitorFocused ? 0.16 : 0.07)
        Behavior on color { ColorAnimation { duration: 200 } }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: Theme.underline
            color: root.monitorFocused ? Theme.accent : Theme.iconMid
            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }

    // ---- cells -------------------------------------------------------------
    Row {
        anchors.fill: parent

        Repeater {
            model: root.count

            Item {
                id: ws
                required property int index
                readonly property int wsId: index + 1
                readonly property var hws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                readonly property int windows: hws?.toplevels.values.length ?? 0
                readonly property bool active: root.activeId === wsId
                readonly property bool urgent: hws?.urgent ?? false

                width: root.cell
                height: root.height

                Label {
                    id: num
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: ws.windows > 0 ? -3 : 0
                    text: ws.wsId
                    color: ws.urgent ? Theme.crit
                        : ws.active ? (root.monitorFocused ? Theme.accent : Theme.mainFg)
                        : ws.windows > 0 ? Theme.subtext1 : Theme.surface2
                    scale: ws.active ? 1.15 : hover.containsMouse ? 1.08 : 1.0
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 150 } }
                }

                // One dot per window, up to four.
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: num.bottom
                    anchors.topMargin: -1
                    spacing: 2
                    opacity: ws.windows > 0 ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Repeater {
                        model: Math.min(4, ws.windows)
                        Rectangle {
                            width: 3
                            height: 3
                            radius: 1.5
                            color: ws.active && root.monitorFocused ? Theme.accent : Theme.overlay0
                        }
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${ws.wsId} })`)
                }
            }
        }
    }

    // Scroll to step through workspaces.
    WheelHandler {
        onWheel: e => {
            const next = Math.max(1, Math.min(root.count, root.activeId + (e.angleDelta.y < 0 ? 1 : -1)));
            if (next !== root.activeId) Hyprland.dispatch(`hl.dsp.focus({ workspace = ${next} })`);
        }
    }
}
