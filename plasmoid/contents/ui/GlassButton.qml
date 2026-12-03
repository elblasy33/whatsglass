import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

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

    readonly property color fg: Kirigami.Theme.textColor

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: btn.active
               ? Qt.rgba(btn.accentColor.r, btn.accentColor.g, btn.accentColor.b, 0.28)
               : (ma.containsMouse ? Qt.rgba(fg.r, fg.g, fg.b, 0.18) : Qt.rgba(fg.r, fg.g, fg.b, 0.08))
        border.width: 1
        border.color: btn.active
                      ? Qt.rgba(btn.accentColor.r, btn.accentColor.g, btn.accentColor.b, 0.80)
                      : Qt.rgba(fg.r, fg.g, fg.b, ma.containsMouse ? 0.30 : 0.14)

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }

        Text {
            anchors.centerIn: parent
            text: btn.iconText
            color: btn.active ? "#ffffff" : Qt.rgba(fg.r, fg.g, fg.b, ma.containsMouse ? 1.0 : 0.84)
            font.pixelSize: 13
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }

    QQC2.ToolTip.visible: ma.containsMouse && btn.tooltip.length > 0
    QQC2.ToolTip.delay: 450
    QQC2.ToolTip.text: btn.tooltip
}
