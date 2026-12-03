import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: sheet

    property bool open: false
    signal closeRequested()

    visible: opacity > 0.01
    opacity: open ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 160 } }

    radius: 16
    color: Qt.rgba(0.06, 0.09, 0.16, 0.92)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.18)

    // Absorb clicks so they don't pass through to WhatsApp behind the sheet
    MouseArea {
        anchors.fill: parent
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 14
        contentWidth: width
        contentHeight: contentCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: contentCol
            width: parent.width
            spacing: 12

            // Title row
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "WhatsGlass Settings"
                    color: "#ffffff"
                    font.pixelSize: 14
                    font.bold: true
                    Layout.fillWidth: true
                }
                GlassButton {
                    iconText: "✕"
                    tooltip: "Close settings"
                    buttonSize: 26
                    onClicked: sheet.closeRequested()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(1, 1, 1, 0.10)
            }

            // Window Mode selector
            Text {
                text: "WIDGET MODE  (Shortcut: Meta+W)"
                color: Qt.rgba(1, 1, 1, 0.55)
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 0.8
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [
                        { label: "📌 Desktop Pinned", floating: false },
                        { label: "⬆ Floating Overlay", floating: true }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 10
                        readonly property bool selected: controller.floatingMode === modelData.floating
                        color: selected ? Qt.rgba(0.15, 0.83, 0.40, 0.25) : Qt.rgba(1, 1, 1, 0.06)
                        border.width: 1
                        border.color: selected ? Qt.rgba(0.15, 0.83, 0.40, 0.80) : Qt.rgba(1, 1, 1, 0.12)

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: selected ? "#ffffff" : Qt.rgba(1, 1, 1, 0.78)
                            font.pixelSize: 12
                            font.weight: selected ? Font.DemiBold : Font.Normal
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: controller.floatingMode = modelData.floating
                        }
                    }
                }
            }

            // Size presets
            Text {
                text: "QUICK SIZE PRESETS"
                color: Qt.rgba(1, 1, 1, 0.55)
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 0.8
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [
                        { label: "Compact", w: 400, h: 700 },
                        { label: "Medium",  w: 560, h: 740 },
                        { label: "Wide",    w: 940, h: 720 }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 30
                        radius: 9
                        color: presetMa.containsMouse ? Qt.rgba(1, 1, 1, 0.15) : Qt.rgba(1, 1, 1, 0.07)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.12)
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: "#ffffff"
                            font.pixelSize: 11
                        }
                        MouseArea {
                            id: presetMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: controller.setPresetSize(modelData.w, modelData.h)
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(1, 1, 1, 0.10)
            }

            // Toggle switches
            component GlassToggleRow: RowLayout {
                property string label: ""
                property bool checked: false
                signal toggled(bool val)
                Layout.fillWidth: true

                Text {
                    text: label
                    color: Qt.rgba(1, 1, 1, 0.88)
                    font.pixelSize: 12
                    Layout.fillWidth: true
                }

                Rectangle {
                    width: 40
                    height: 22
                    radius: 11
                    color: checked ? "#25d366" : Qt.rgba(1, 1, 1, 0.16)
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle {
                        width: 16
                        height: 16
                        radius: 8
                        y: 3
                        x: checked ? 21 : 3
                        color: "#ffffff"
                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: toggled(!checked)
                    }
                }
            }

            GlassToggleRow {
                label: "Frosted Glass Theme"
                checked: controller.glassEnabled
                onToggled: (v) => controller.glassEnabled = v
            }

            // Glass opacity slider
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                visible: controller.glassEnabled

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Glass Tint Opacity"
                        color: Qt.rgba(1, 1, 1, 0.72)
                        font.pixelSize: 11
                        Layout.fillWidth: true
                    }
                    Text {
                        text: Math.round(controller.glassOpacity * 100) + "%"
                        color: "#25d366"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }

                Slider {
                    Layout.fillWidth: true
                    from: 0.25
                    to: 0.95
                    stepSize: 0.02
                    value: controller.glassOpacity
                    onMoved: controller.glassOpacity = value
                }
            }

            // Zoom slider
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Interface Zoom"
                        color: Qt.rgba(1, 1, 1, 0.72)
                        font.pixelSize: 11
                        Layout.fillWidth: true
                    }
                    Text {
                        text: Math.round(controller.zoomFactor * 100) + "%"
                        color: "#25d366"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }

                Slider {
                    Layout.fillWidth: true
                    from: 0.70
                    to: 1.35
                    stepSize: 0.05
                    value: controller.zoomFactor
                    onMoved: controller.zoomFactor = value
                }
            }

            GlassToggleRow {
                label: "Auto Single-Column when Narrow"
                checked: controller.autoCompact
                onToggled: (v) => controller.autoCompact = v
            }

            GlassToggleRow {
                label: "Privacy Blur Shield"
                checked: controller.privacyBlur
                onToggled: (v) => controller.privacyBlur = v
            }

            GlassToggleRow {
                label: "Mute Desktop Notifications"
                checked: controller.notificationsMuted
                onToggled: (v) => controller.notificationsMuted = v
            }

            GlassToggleRow {
                label: "Start Automatically on Login"
                checked: controller.autostartEnabled
                onToggled: (v) => controller.autostartEnabled = v
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(1, 1, 1, 0.10)
            }

            // Utility action buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [
                        { label: "Downloads", action: "downloads" },
                        { label: "Reset Pos", action: "reset" },
                        { label: "Reload",    action: "reload" },
                        { label: "Quit",      action: "quit", danger: true }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 30
                        radius: 9
                        color: modelData.danger
                               ? (actMa.containsMouse ? Qt.rgba(0.95, 0.25, 0.35, 0.45) : Qt.rgba(0.95, 0.25, 0.35, 0.22))
                               : (actMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07))
                        border.width: 1
                        border.color: modelData.danger ? Qt.rgba(0.95, 0.25, 0.35, 0.55) : Qt.rgba(1, 1, 1, 0.12)

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: "#ffffff"
                            font.pixelSize: 11
                        }
                        MouseArea {
                            id: actMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.action === "downloads") controller.openDownloadsFolder()
                                else if (modelData.action === "reset") controller.resetGeometry()
                                else if (modelData.action === "reload") {
                                    controller.requestReload()
                                    sheet.closeRequested()
                                } else if (modelData.action === "quit") controller.quitApp()
                            }
                        }
                    }
                }
            }
        }
    }
}
