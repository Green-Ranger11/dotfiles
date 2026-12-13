import QtQuick
import QtQuick.Layouts

// Month grid for the clock's card. Monday first, today filled green,
// weekends and other months' days dimmed. Arrows / scroll change the month,
// clicking the month title jumps back to today.
ColumnLayout {
    id: cal
    property date today: new Date()
    // First day of the month on show.
    property date shown: new Date(today.getFullYear(), today.getMonth(), 1)
    spacing: 6

    function step(n) { cal.shown = new Date(shown.getFullYear(), shown.getMonth() + n, 1); }

    // 42 cells (6 weeks) starting on the Monday on/before the 1st.
    readonly property var cells: {
        const first = new Date(shown.getFullYear(), shown.getMonth(), 1);
        const lead = (first.getDay() + 6) % 7;
        const out = [];
        for (let i = 0; i < 42; i++)
            out.push(new Date(first.getFullYear(), first.getMonth(), 1 - lead + i));
        return out;
    }

    RowLayout {
        Layout.fillWidth: true

        Repeater {
            model: [{ t: "‹", n: -1 }]
            delegate: navBtn
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDate(cal.shown, "MMMM yyyy")
            color: titleMouse.containsMouse ? Theme.accent : Theme.mainFg
            MouseArea {
                id: titleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: cal.shown = new Date(cal.today.getFullYear(), cal.today.getMonth(), 1)
            }
        }
        Repeater {
            model: [{ t: "›", n: 1 }]
            delegate: navBtn
        }
    }

    Component {
        id: navBtn
        Rectangle {
            required property var modelData
            implicitWidth: 26
            implicitHeight: 24
            radius: Theme.radius
            color: m.containsMouse ? Theme.surface1 : "transparent"
            Label { anchors.centerIn: parent; text: modelData.t; color: Theme.subtext1; font.pixelSize: Theme.fontSize + 4 }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cal.step(modelData.n) }
        }
    }

    GridLayout {
        columns: 7
        columnSpacing: 2
        rowSpacing: 2

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Label {
                required property string modelData
                required property int index
                Layout.preferredWidth: 32
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: index >= 5 ? Theme.overlay0 : Theme.subtext0
                font.weight: Font.Normal
                font.pixelSize: Theme.fontSize - 2
            }
        }

        Repeater {
            model: cal.cells
            Rectangle {
                required property var modelData
                readonly property bool inMonth: modelData.getMonth() === cal.shown.getMonth()
                readonly property bool isToday: modelData.toDateString() === cal.today.toDateString()
                readonly property bool weekend: modelData.getDay() === 0 || modelData.getDay() === 6
                Layout.preferredWidth: 32
                Layout.preferredHeight: 26
                radius: Theme.radius
                color: isToday ? Theme.accent : "transparent"
                border.width: !isToday && dayMouse.containsMouse ? 1 : 0
                border.color: Theme.surface2

                Label {
                    anchors.centerIn: parent
                    text: modelData.getDate()
                    color: isToday ? Theme.crust : !inMonth ? Theme.surface1 : weekend ? Theme.subtext0 : Theme.mainFg
                    font.weight: isToday ? Font.Bold : Font.Normal
                    font.pixelSize: Theme.fontSize - 1
                }
                MouseArea { id: dayMouse; anchors.fill: parent; hoverEnabled: true }
            }
        }
    }

    // Scroll anywhere on the calendar to change month.
    WheelHandler { onWheel: e => cal.step(e.angleDelta.y < 0 ? 1 : -1) }
}
