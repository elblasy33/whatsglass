import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Round glass icon button. The widget frame is always dark glass, so colours
// are fixed light-on-dark instead of following the Plasma colour scheme
// (a light scheme would otherwise give dark icons on a dark frame).
QQC2.AbstractButton {
    id: btn

    property string iconName: ""
    property string tooltip: ""
    property bool active: false
    property color accentColor: "#25d366"
    property int buttonSize: Kirigami.Units.gridUnit + Kirigami.Units.largeSpacing + 4

    readonly property color fg: "#e9edef"

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Accessible.name: tooltip
    Accessible.role: Accessible.Button

    background: Rectangle {
        radius: width / 2
        color: btn.active
               ? Qt.rgba(btn.accentColor.r, btn.accentColor.g, btn.accentColor.b, btn.hovered ? 0.36 : 0.26)
               : Qt.rgba(1, 1, 1, btn.down ? 0.22 : (btn.hovered ? 0.14 : 0.06))
        border.width: 1
        border.color: btn.visualFocus
                      ? "#25d366"
                      : (btn.active
                         ? Qt.rgba(btn.accentColor.r, btn.accentColor.g, btn.accentColor.b, 0.75)
                         : Qt.rgba(1, 1, 1, btn.hovered ? 0.26 : 0.12))

        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }

    contentItem: Item {
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.small
            height: width
            source: btn.iconName
            isMask: true
            color: btn.active ? "#ffffff" : Qt.rgba(1, 1, 1, btn.hovered ? 1.0 : 0.82)
        }
    }

    scale: down ? 0.92 : 1.0
    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutQuad } }

    QQC2.ToolTip.visible: hovered && tooltip.length > 0
    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
    QQC2.ToolTip.text: tooltip
}
