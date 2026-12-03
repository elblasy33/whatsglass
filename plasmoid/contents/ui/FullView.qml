import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: full

    property var app

    Layout.preferredWidth: Kirigami.Units.gridUnit * 24
    Layout.preferredHeight: Kirigami.Units.gridUnit * 38
    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
    Layout.minimumHeight: Kirigami.Units.gridUnit * 22

    readonly property var cfg: Plasmoid.configuration
    readonly property color fg: Kirigami.Theme.textColor
    readonly property bool isCompactLayout: cfg.autoCompact
                                            ? (width < cfg.compactThreshold)
                                            : cfg.forceCompact

    property string toastText: ""

    function showToast(msg) {
        toastText = msg
        toastTimer.restart()
    }

    Timer {
        id: toastTimer
        interval: 3200
        onTriggered: full.toastText = ""
    }

    // Outer frosted glass frame matching Aurora Waves
    Rectangle {
        anchors.fill: parent
        radius: 18
        clip: true
        color: cfg.glassEnabled
               ? Qt.rgba(0.07, 0.10, 0.20, Math.min(0.86, cfg.glassOpacity * 0.72))
               : "#111b21"
        border.width: 1
        border.color: Qt.rgba(fg.r, fg.g, fg.b, cfg.glassEnabled ? 0.18 : 0.10)

        Behavior on color { ColorAnimation { duration: 180 } }

        // Upper glass sheen reflection (Aurora Waves signature touch)
        Rectangle {
            visible: cfg.glassEnabled
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 1
            }
            height: 96
            radius: 17
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 1
            spacing: 0

            // =====================================================
            //  HEADER BAR
            // =====================================================
            Item {
                visible: cfg.showHeader
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? 40 : 0

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 6
                    layoutDirection: app.rtl ? Qt.RightToLeft : Qt.LeftToRight

                    // Emerald glowing dot
                    Rectangle {
                        width: 10
                        height: 10
                        radius: 5
                        color: "#25d366"
                        border.width: 1.5
                        border.color: Qt.rgba(1, 1, 1, 0.65)
                    }

                    Text {
                        text: app.t("WhatsGlass")
                        color: "#ffffff"
                        font.pixelSize: 13
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    // Mode pill
                    Rectangle {
                        visible: cfg.showModePill && full.width >= 360
                        height: 18
                        radius: 9
                        implicitWidth: modeTxt.implicitWidth + 12
                        color: Qt.rgba(1, 1, 1, 0.09)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.14)

                        Text {
                            id: modeTxt
                            anchors.centerIn: parent
                            text: app.poppedOut ? app.t("Float") : app.t("Desktop")
                            color: Qt.rgba(1, 1, 1, 0.78)
                            font.pixelSize: 10
                        }
                    }

                    // Unread count badge
                    Rectangle {
                        visible: app.unreadCount > 0
                        height: 18
                        radius: 9
                        implicitWidth: Math.max(20, unreadLbl.implicitWidth + 10)
                        color: "#ff3b5c"

                        Text {
                            id: unreadLbl
                            anchors.centerIn: parent
                            text: app.unreadCount > 99 ? "99+" : String(app.unreadCount)
                            color: "#ffffff"
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Privacy Blur
                    GlassButton {
                        iconText: cfg.privacyBlur ? "🙈" : "👁"
                        active: cfg.privacyBlur
                        accentColor: "#f59e0b"
                        tooltip: cfg.privacyBlur ? app.t("Privacy Blur ON (Click to reveal)") : app.t("Enable Privacy Blur")
                        onClicked: cfg.privacyBlur = !cfg.privacyBlur
                    }

                    // Manual Compact / Two-Pane Toggle
                    GlassButton {
                        iconText: full.isCompactLayout ? "⬌" : "◫"
                        active: full.isCompactLayout
                        accentColor: "#38bdf8"
                        tooltip: full.isCompactLayout ? app.t("Compact Mode ON") : app.t("Toggle Compact Single-Column Mode")
                        onClicked: {
                            cfg.autoCompact = false
                            cfg.forceCompact = !full.isCompactLayout
                        }
                    }

                    // Frosted Glass Toggle
                    GlassButton {
                        iconText: "✦"
                        active: cfg.glassEnabled
                        accentColor: "#a78bfa"
                        tooltip: cfg.glassEnabled ? app.t("Frosted Glass ON (Click for Classic)") : app.t("Enable Frosted Glass")
                        onClicked: cfg.glassEnabled = !cfg.glassEnabled
                    }

                    // Pop-out Floating Window Toggle
                    GlassButton {
                        iconText: app.poppedOut ? "📌" : "⬆"
                        active: app.poppedOut
                        tooltip: app.poppedOut ? app.t("Dock back into widget") : app.t("Pop out into floating window")
                        onClicked: app.togglePopout()
                    }

                    // Reload
                    GlassButton {
                        iconText: "↻"
                        tooltip: app.t("Reload WhatsApp")
                        onClicked: app.reloadWeb()
                    }

                    // Open in external browser
                    GlassButton {
                        iconText: "↗"
                        tooltip: app.t("Open in Browser")
                        onClicked: Qt.openUrlExternally("https://web.whatsapp.com")
                    }
                }

                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        leftMargin: 10
                        rightMargin: 10
                    }
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.10)
                }
            }

            // =====================================================
            //  CONTENT AREA (Hosts WebView when docked, or placeholder when popped out)
            // =====================================================
            Item {
                id: dockSlot
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                Layout.bottomMargin: 6
                clip: true

                Component.onCompleted: app.dockTarget = dockSlot
                onWidthChanged: {
                    if (!app.poppedOut) app.activeWidth = width
                }

                // Shown inside desktop widget when popped out into floating window
                Rectangle {
                    visible: app.poppedOut
                    anchors.fill: parent
                    radius: 12
                    color: Qt.rgba(0.06, 0.09, 0.17, 0.45)

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 12

                        Image {
                            Layout.alignment: Qt.AlignHCenter
                            source: Qt.resolvedUrl("../images/whatsglass.svg")
                            sourceSize: Qt.size(56, 56)
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: app.t("Popped out to floating window")
                            color: "#eef2ff"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: retTxt.implicitWidth + 28
                            height: 34
                            radius: 17
                            color: retMa.containsMouse ? "#25d366" : Qt.rgba(0.15, 0.83, 0.40, 0.25)
                            border.width: 1
                            border.color: "#25d366"

                            Text {
                                id: retTxt
                                anchors.centerIn: parent
                                text: app.t("Return to Widget")
                                color: "#ffffff"
                                font.pixelSize: 12
                                font.bold: true
                            }

                            MouseArea {
                                id: retMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: app.togglePopout()
                            }
                        }
                    }
                }

                // Graceful fallback card if QtWebEngine is not installed on a KDE Store user's system
                Rectangle {
                    visible: app.webEngineMissing
                    anchors.fill: parent
                    radius: 12
                    color: Qt.rgba(0.08, 0.10, 0.18, 0.82)

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 32, 340)
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: "⚠ " + app.t("QtWebEngine module not found")
                            color: "#fbbf24"
                            font.pixelSize: 14
                            font.bold: true
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: app.t("Install Qt6 WebEngine to run WhatsGlass inside KDE Plasma:")
                            color: Qt.rgba(1, 1, 1, 0.82)
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: cmdTxt.implicitHeight + 16
                            radius: 10
                            color: Qt.rgba(0, 0, 0, 0.45)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.12)

                            TextEdit {
                                id: cmdTxt
                                anchors.fill: parent
                                anchors.margins: 8
                                readOnly: true
                                selectByMouse: true
                                color: "#7bf5a8"
                                font.family: "monospace"
                                font.pixelSize: 11
                                wrapMode: TextEdit.Wrap
                                text: "Ubuntu/Debian:\n  sudo apt install qml6-module-qtwebengine\n\nArch Linux:\n  sudo pacman -S qt6-webengine\n\nFedora:\n  sudo dnf install qt6-qtwebengine"
                            }
                        }
                    }
                }

                // Download / status toast
                Rectangle {
                    z: 20
                    visible: full.toastText.length > 0
                    anchors {
                        horizontalCenter: parent.horizontalCenter
                        bottom: parent.bottom
                        bottomMargin: 10
                    }
                    height: 30
                    radius: 15
                    width: Math.min(parent.width - 20, toastLbl.implicitWidth + 24)
                    color: Qt.rgba(0.08, 0.12, 0.22, 0.92)
                    border.width: 1
                    border.color: Qt.rgba(0.15, 0.83, 0.40, 0.65)

                    Text {
                        id: toastLbl
                        anchors.centerIn: parent
                        text: full.toastText
                        color: "#ffffff"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, parent.width - 16)
                    }
                }
            }
        }
    }
}
