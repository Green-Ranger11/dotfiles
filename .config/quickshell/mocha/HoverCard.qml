import QtQuick
import QtQuick.Layouts

// Body of a bar hover popup (Segment.details). Rows:
//   { h: "Section" }                  heading
//   { k: "Clock", v: "1.2 GHz" }      key / value, value colour via c
//   { k: "Load", v: "40%", f: 0.4 }   + meter under the value (f = 0..1)
//   { k: "Mode", buttons: [{ icon: "", label: "Eco", on: true, act: () => ... }] }
//                                     segmented switch (pinned cards only
//                                     get clicks, hovering ones vanish first)
ColumnLayout {
    id: card
    property var rows: []
    spacing: 3

    Repeater {
        model: card.rows

        delegate: ColumnLayout {
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 2

            Label {
                visible: modelData.h !== undefined
                Layout.topMargin: index > 0 ? 6 : 0
                text: modelData.h ?? ""
                color: Theme.accent
                font.pixelSize: Theme.fontSize - 1
            }
            Rectangle {
                visible: modelData.h !== undefined
                Layout.fillWidth: true
                Layout.bottomMargin: 2
                height: 1
                color: Theme.surface1
            }

            // Segmented switch.
            RowLayout {
                visible: modelData.buttons !== undefined
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 14

                Label {
                    Layout.preferredWidth: 96
                    text: modelData.k ?? ""
                    color: Theme.subtext0
                    font.weight: Font.Normal
                    font.pixelSize: Theme.fontSize - 1
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: modelData.buttons ?? []
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: btn.implicitHeight + 8
                            implicitWidth: btn.implicitWidth + 16
                            radius: Theme.radius
                            color: modelData.on ? Theme.accent : hover.containsMouse ? Theme.surface1 : Theme.surface0
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Label {
                                id: btn
                                anchors.centerIn: parent
                                text: (modelData.icon ? modelData.icon + " " : "") + modelData.label
                                color: modelData.on ? Theme.crust : Theme.mainFg
                                font.pixelSize: Theme.fontSize - 2
                            }
                            MouseArea {
                                id: hover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: modelData.act()
                            }
                        }
                    }
                }
            }

            RowLayout {
                visible: modelData.h === undefined && modelData.buttons === undefined
                Layout.fillWidth: true
                spacing: 14

                Label {
                    // Long keys (Bluetooth device names) elide instead of
                    // overrunning the value column.
                    Layout.minimumWidth: 96
                    Layout.maximumWidth: 170
                    elide: Text.ElideRight
                    text: modelData.k ?? ""
                    color: Theme.subtext0
                    font.weight: Font.Normal
                    font.pixelSize: Theme.fontSize - 1
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 170
                    spacing: 2
                    Label {
                        Layout.alignment: Qt.AlignRight
                        text: modelData.v ?? ""
                        color: modelData.c ?? Theme.mainFg
                        font.pixelSize: Theme.fontSize - 1
                    }
                    Rectangle {
                        visible: modelData.f !== undefined
                        Layout.fillWidth: true
                        height: 3
                        color: Theme.surface0
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, modelData.f ?? 0))
                            height: parent.height
                            color: modelData.c ?? Theme.accent
                            Behavior on width { NumberAnimation { duration: 250 } }
                        }
                    }
                }
            }
        }
    }
}
