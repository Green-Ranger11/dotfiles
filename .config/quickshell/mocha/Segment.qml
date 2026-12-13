import QtQuick
import QtQuick.Layouts
import Quickshell

// One tab in the bar: flat; a faint tint on hover, tint + green underline
// while active or while its card is open.
Item {
    id: seg
    default property alias content: row.data
    property int padding: Theme.padding
    property bool interactive: false
    property bool active: false
    // Kept so modules can still name a colour; the tab style ignores fills.
    property color bg: "transparent"
    // Hover text shown in a small popup under the segment after a short
    // pause. Non-interactive segments get hover tracking for it but keep
    // passing clicks through.
    property string tooltip: ""
    // Rich hover card instead of the one-line tooltip (see HoverCard.qml).
    property var details: []
    property string detailsTitle: ""
    // Custom card body (e.g. the clock's Calendar). Click-only, no hover.
    property Component card: null
    readonly property bool hasCard: details.length > 0 || card !== null
    // Interactive segments keep their own click (picker, toggle); their
    // card is hover-only and says what a click does.
    readonly property bool clickOpens: hasCard && !interactive
    property string clickHint: ""
    readonly property bool hasPopup: tooltip !== "" || details.length > 0
    // Cards (details) open on click so their buttons can be used; they
    // close on an outside click unless pinned with the card's pin button.
    readonly property bool opened: Sys.openSeg === seg
    readonly property bool pinned: opened && Sys.pinLocked
    readonly property bool clickable: interactive || hasCard

    Layout.fillHeight: true
    implicitWidth: row.implicitWidth + padding * 2

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }

    // Hover: a faint accent tint fades in behind the segment (same look as
    // the workspace highlight). Open card / active: tint + accent underline.
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        anchors.leftMargin: 2
        anchors.rightMargin: 2
        radius: Theme.radius
        color: Theme.accent
        opacity: seg.opened || seg.active ? 0.16 : (seg.clickable || seg.hasPopup) && mouse.containsMouse ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        width: seg.active || seg.opened ? parent.width - 4 : 0
        height: Theme.underline
        color: Theme.accent

        Behavior on width {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: seg.interactive || seg.hasPopup || seg.hasCard
        hoverEnabled: enabled
        acceptedButtons: seg.clickable ? (Qt.LeftButton | Qt.MiddleButton | Qt.RightButton) : Qt.NoButton
        onClicked: m => {
            if (seg.clickOpens && m.button === Qt.LeftButton) {
                if (seg.opened) Sys.closeCard();
                else { Sys.openSeg = seg; Sys.pinLocked = false; }
            } else
                seg.clicked(m);
        }
        onWheel: w => seg.wheel(w)
    }

    // Tell the catcher where the card is: anchored bottom-centre of the
    // segment, popupGap below it, clamped to the screen like the compositor does.
    function publishRect() {
        if (!opened) return;
        const p = seg.mapToItem(null, 0, 0);
        const w = popup.implicitWidth, h = popup.implicitHeight;
        const sw = QsWindow.window?.screen?.width ?? 99999;
        const x = Math.max(0, Math.min(sw - w, p.x + seg.width / 2 - w / 2));
        Sys.openScreen = QsWindow.window?.screen ?? null;
        Sys.openRect = Qt.rect(x - 8, p.y + seg.height + Theme.popupGap - 4, w + 16, h + 12);
    }
    onOpenedChanged: publishRect()

    readonly property bool wantPopup: opened || (hasPopup && mouse.containsMouse && !tipDelay.running && Sys.openSeg === null)

    Timer {
        id: tipDelay
        interval: 450
        running: seg.hasPopup && mouse.containsMouse
    }

    PopupWindow {
        id: popup
        anchor.item: seg
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        // Margins shrink the anchor rect; a negative bottom pushes the card
        // down off the bar (margins.top did nothing for a Bottom anchor).
        anchor.margins.bottom: -Theme.popupGap
        visible: seg.wantPopup
        // Outside clicks are caught by shell.qml's catcher layer (an xdg
        // popup grab isn't dismissed reliably by Hyprland for layer popups).
        onImplicitWidthChanged: seg.publishRect()
        onImplicitHeightChanged: seg.publishRect()
        color: "transparent"
        implicitWidth: body.implicitWidth + (seg.hasCard ? 28 : 16)
        implicitHeight: body.implicitHeight + (seg.hasCard ? 22 : 10)

        Rectangle {
            anchors.fill: parent
            color: Theme.popupBg
            border.width: 1
            border.color: Theme.mainBr
            radius: Theme.radius

            ColumnLayout {
                id: body
                anchors.centerIn: parent
                spacing: 6

                Label {
                    visible: !seg.hasCard
                    text: seg.tooltip
                    color: Theme.mainFg
                }
                RowLayout {
                    visible: seg.hasCard
                    Layout.fillWidth: true
                    Label {
                        text: seg.detailsTitle
                        color: Theme.mainFg
                    }
                    Item { Layout.fillWidth: true }
                    Label {
                        visible: !seg.opened
                        text: seg.clickOpens ? "click for options" : seg.clickHint
                        color: Theme.overlay0
                        font.weight: Font.Normal
                        font.pixelSize: Theme.fontSize - 3
                    }
                    // Pin (keep open on outside clicks) and close.
                    Repeater {
                        model: seg.opened ? [
                            { glyph: Sys.pinLocked ? "󰐃" : "󰐄", on: Sys.pinLocked, act: () => Sys.pinLocked = !Sys.pinLocked },
                            { glyph: "\u2715", on: false, act: () => Sys.closeCard() }
                        ] : []
                        delegate: Rectangle {
                            required property var modelData
                            implicitWidth: 24
                            implicitHeight: 22
                            radius: Theme.radius
                            color: modelData.on ? Theme.accent : btnMouse.containsMouse ? Theme.surface1 : "transparent"
                            Label {
                                anchors.centerIn: parent
                                text: modelData.glyph
                                color: modelData.on ? Theme.crust : Theme.subtext0
                                font.weight: Font.Normal
                                font.pixelSize: Theme.fontSize - 1
                            }
                            MouseArea {
                                id: btnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: modelData.act()
                            }
                        }
                    }
                }
                HoverCard {
                    visible: seg.details.length > 0
                    rows: seg.details
                }
                Loader {
                    active: seg.card !== null && seg.opened
                    visible: active
                    sourceComponent: seg.card
                }
            }
        }
    }

    signal clicked(var mouse)
    signal wheel(var event)
}
