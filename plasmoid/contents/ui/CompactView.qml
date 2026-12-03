import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: compact

    property var app

    Layout.minimumWidth: Kirigami.Units.iconSizes.smallMedium
    Layout.minimumHeight: Kirigami.Units.iconSizes.smallMedium
    Layout.preferredWidth: Kirigami.Units.iconSizes.medium
    Layout.preferredHeight: Kirigami.Units.iconSizes.medium

    readonly property bool showBadge: Plasmoid.configuration.compactShowBadge && app.unreadCount > 0

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) * 0.28
        color: ma.containsMouse ? Qt.rgba(0.15, 0.83, 0.40, 0.22) : "transparent"
        border.width: ma.containsMouse ? 1 : 0
        border.color: Qt.rgba(0.15, 0.83, 0.40, 0.55)
        Behavior on color { ColorAnimation { duration: 140 } }
    }

    Image {
        anchors.fill: parent
        anchors.margins: Math.max(2, Math.round(Math.min(width, height) * 0.08))
        source: Qt.resolvedUrl("../images/whatsglass.svg")
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }

    // Live unread message badge pill
    Rectangle {
        visible: compact.showBadge
        anchors.top: parent.top
        anchors.right: parent.right
        height: Math.max(15, Math.round(parent.height * 0.44))
        width: Math.max(height, badgeTxt.implicitWidth + 7)
        radius: height / 2
        color: "#ff3b5c"
        border.width: 1.5
        border.color: Qt.rgba(0.08, 0.10, 0.14, 0.90)

        Text {
            id: badgeTxt
            anchors.centerIn: parent
            text: app.unreadCount > 99 ? "99+" : String(app.unreadCount)
            color: "#ffffff"
            font.pixelSize: Math.max(9, Math.round(parent.height * 0.62))
            font.bold: true
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: app.expanded = !app.expanded
    }
}
