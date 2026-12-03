import QtQuick
import QtQuick.Controls

Item {
    id: btn

    property string iconText: ""
    property string tooltip: ""
    property bool active: false
    property color accentColor: "#25d366"
    property int buttonSize: 28

    signal clicked()

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    width: buttonSize
    height: buttonSize

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: btn.active
               ? Qt.rgba(btn.accentColor.r, btn.accentColor.g, btn.accentColor.b, 0.28)
               : (mouseArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.06))
        border.width: 1
        border.color: btn.active
                      ? Qt.rgba(btn.accentColor.r, btn.accentColor.g, btn.accentColor.b, 0.78)
                      : (mouseArea.containsMouse ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(1, 1, 1, 0.12))

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }

        Text {
            anchors.centerIn: parent
            text: btn.iconText
            color: btn.active ? "#ffffff" : Qt.rgba(1, 1, 1, mouseArea.containsMouse ? 0.98 : 0.80)
            font.pixelSize: 13
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }

    ToolTip.visible: mouseArea.containsMouse && btn.tooltip.length > 0
    ToolTip.delay: 450
    ToolTip.text: btn.tooltip
}
