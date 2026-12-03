import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Item {
    id: full

    property var app

    Layout.preferredWidth: Kirigami.Units.gridUnit * 24
    Layout.preferredHeight: Kirigami.Units.gridUnit * 38
    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
    Layout.minimumHeight: Kirigami.Units.gridUnit * 22

    readonly property var cfg: Plasmoid.configuration
    readonly property bool isCompactLayout: app.effectiveCompact
    // When Plasma already draws a (blurred) frame — desktop default background or the
    // panel popup — draw only the glass tint inside it, not a second border.
    readonly property bool inAppletPopup: !!Window.window && Window.window.backgroundHints !== undefined
    readonly property bool hostFramed: inAppletPopup
                                       || (Plasmoid.effectiveBackgroundHints
                                           & (PlasmaCore.Types.StandardBackground | PlasmaCore.Types.TranslucentBackground)) !== 0

    // With the panel's "Adaptive" opacity, Plasma switches panel popups to an opaque
    // SolidBackground whenever a window is maximized — so the glass vanished as soon
    // as the popup opened over another app. In glass mode keep the popup translucent;
    // otherwise follow what Plasma itself would choose.
    function syncPopupBackground() {
        const w = full.Window.window
        if (!full.inAppletPopup) {
            return  // desktop containment or the floating window: not an applet popup
        }
        const prefersOpaque = (Plasmoid.containmentDisplayHints
                               & PlasmaCore.Types.ContainmentPrefersOpaqueBackground) !== 0
        const wanted = (!cfg.glassEnabled && prefersOpaque)
                       ? PlasmaCore.AppletPopup.SolidBackground
                       : PlasmaCore.AppletPopup.StandardBackground
        if (w.backgroundHints !== wanted) {
            w.backgroundHints = wanted
        }
    }
    Window.onWindowChanged: syncPopupBackground()
    Component.onCompleted: syncPopupBackground()
    Connections {
        target: full.Window.window
        ignoreUnknownSignals: true
        function onBackgroundHintsChanged() { full.syncPopupBackground() }
        function onVisibleChanged() { full.syncPopupBackground() }
    }
    Connections {
        target: Plasmoid
        function onContainmentDisplayHintsChanged() { full.syncPopupBackground() }
    }
    Connections {
        target: cfg
        function onGlassEnabledChanged() { full.syncPopupBackground() }
    }

    property string toastText: ""
    property bool toastShown: false

    // Manual override that falls back to automatic: choosing the layout that
    // automatic mode would pick anyway re-enables automatic switching, so a
    // single click can never leave the widget stuck in one layout.
    function toggleCompact() {
        const next = !full.isCompactLayout
        cfg.forceCompact = next
        cfg.autoCompact = (next === app.autoCompactWouldBe)
    }

    function resetCompactToAuto() {
        cfg.forceCompact = false
        cfg.autoCompact = true
    }

    // Never leave the popup floating when the widget itself is hidden
    onVisibleChanged: if (!visible) transparencyPopup.close()

    function openTransparency(anchorItem) {
        if (transparencyPopup.opened) {
            transparencyPopup.close()
            return
        }
        const p = anchorItem.mapToItem(full, 0, anchorItem.height + 6)
        transparencyPopup.x = Math.max(8, Math.min(full.width - transparencyPopup.width - 8,
                                                   p.x + anchorItem.width / 2 - transparencyPopup.width / 2))
        transparencyPopup.y = p.y
        transparencyPopup.open()
    }

    // Quick, live content-transparency control
    QQC2.Popup {
        id: transparencyPopup
        width: Math.min(full.width - 16, Kirigami.Units.gridUnit * 15)
        padding: Kirigami.Units.largeSpacing
        modal: false
        focus: true
        closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside | QQC2.Popup.CloseOnReleaseOutside

        // Clicks on the web page go to Chromium and never reach the popup's
        // "press outside" handling, so it also closes by itself once the user
        // has let go of the slider and moved away.
        onOpened: popupAutoClose.restart()
        onClosed: popupAutoClose.stop()

        Timer {
            id: popupAutoClose
            interval: 1500
            onTriggered: {
                if (transparencySlider.pressed || popupHover.hovered) {
                    restart()
                } else {
                    transparencyPopup.close()
                }
            }
        }


        background: Rectangle {
            radius: 14
            color: Qt.rgba(0.08, 0.11, 0.20, 0.96)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)
        }

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing
            LayoutMirroring.enabled: app.rtl
            LayoutMirroring.childrenInherit: true

            HoverHandler {
                id: popupHover
                onHoveredChanged: if (!hovered) popupAutoClose.restart()
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: app.t("Content transparency")
                    color: "#ffffff"
                    font.pixelSize: 12
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    text: Math.round(transparencySlider.value) + "%"
                    color: "#38bdf8"
                    font.pixelSize: 12
                    font.bold: true
                }
            }

            QQC2.Slider {
                id: transparencySlider
                Layout.fillWidth: true
                from: 0
                to: 95
                stepSize: 1
                value: cfg.contentTransparency
                onMoved: cfg.contentTransparency = Math.round(value)
                onPressedChanged: if (!pressed) popupAutoClose.restart()
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: app.t("Solid")
                    color: Qt.rgba(1, 1, 1, 0.55)
                    font.pixelSize: 10
                }
                Item { Layout.fillWidth: true }
                QQC2.ToolButton {
                    text: app.t("Reset")
                    font.pixelSize: 10
                    visible: cfg.contentTransparency !== 32
                    onClicked: cfg.contentTransparency = 32
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: app.t("See-through")
                    color: Qt.rgba(1, 1, 1, 0.55)
                    font.pixelSize: 10
                }
            }
        }
    }

    function showToast(msg) {
        toastText = msg
        toastShown = true
        toastTimer.restart()
    }

    Timer {
        id: toastTimer
        interval: 3200
        onTriggered: full.toastShown = false
    }

    // Outer frosted glass frame matching Aurora Waves
    Rectangle {
        anchors.fill: parent
        radius: full.hostFramed ? Kirigami.Units.cornerRadius : 18
        clip: true
        color: cfg.glassEnabled
               // Inside Plasma's own tinted frame a full-strength tint stacks into a
               // second dark layer, so use half of it there.
               ? Qt.rgba(0.07, 0.10, 0.20, Math.min(0.86, cfg.glassOpacity * (full.hostFramed ? 0.36 : 0.72)))
               : "#111b21"
        border.width: full.hostFramed ? 0 : 1
        border.color: Qt.rgba(1, 1, 1, cfg.glassEnabled ? 0.18 : 0.10)

        Behavior on color { ColorAnimation { duration: 180 } }

        // Upper glass sheen reflection (Aurora Waves signature touch)
        Rectangle {
            visible: cfg.glassEnabled && !full.hostFramed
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
            //  Primary actions always visible; secondary ones fold into
            //  an overflow menu when the widget is narrow (phone-like).
            // =====================================================
            Item {
                id: headerBar
                visible: cfg.showHeader
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? Kirigami.Units.gridUnit * 2 + 4 : 0

                readonly property bool narrow: full.width < Kirigami.Units.gridUnit * 24

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Kirigami.Units.largeSpacing
                    anchors.rightMargin: Kirigami.Units.smallSpacing + 4
                    spacing: Kirigami.Units.smallSpacing + 2
                    layoutDirection: app.rtl ? Qt.RightToLeft : Qt.LeftToRight

                    // Status dot: glows while there are unread messages
                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 10
                        implicitHeight: 10
                        radius: 5
                        color: "#25d366"
                        border.width: 1.5
                        border.color: Qt.rgba(1, 1, 1, 0.65)

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.width: 2
                            border.color: "#25d366"
                            opacity: 0
                            visible: app.unreadCount > 0

                            SequentialAnimation on opacity {
                                running: app.unreadCount > 0 && full.visible
                                loops: Animation.Infinite
                                NumberAnimation { from: 0.7; to: 0; duration: 1400; easing.type: Easing.OutQuad }
                                PauseAnimation { duration: 600 }
                            }
                            SequentialAnimation on width {
                                running: app.unreadCount > 0 && full.visible
                                loops: Animation.Infinite
                                NumberAnimation { from: 10; to: 22; duration: 1400; easing.type: Easing.OutQuad }
                                PauseAnimation { duration: 600 }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: app.t("WhatsGlass")
                        color: "#ffffff"
                        font.pixelSize: 13
                        font.bold: true
                        elide: Text.ElideRight
                        horizontalAlignment: app.rtl ? Text.AlignRight : Text.AlignLeft
                    }

                    // Mode pill
                    Rectangle {
                        visible: cfg.showModePill && !headerBar.narrow
                        implicitHeight: 18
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
                        implicitHeight: 18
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

                    GlassButton {
                        iconName: cfg.privacyBlur ? "view-hidden-symbolic" : "view-visible-symbolic"
                        active: cfg.privacyBlur
                        accentColor: "#f59e0b"
                        tooltip: cfg.privacyBlur ? app.t("Privacy Blur ON (Click to reveal)") : app.t("Enable Privacy Blur")
                        onClicked: cfg.privacyBlur = !cfg.privacyBlur
                    }

                    GlassButton {
                        visible: !headerBar.narrow
                        iconName: full.isCompactLayout ? "view-split-left-right" : "smartphone-symbolic"
                        active: full.isCompactLayout
                        accentColor: "#38bdf8"
                        tooltip: (full.isCompactLayout ? app.t("Compact Mode ON") : app.t("Toggle Compact Single-Column Mode"))
                                 + (cfg.autoCompact ? "" : " · " + app.t("Manual (right-click for automatic)"))
                        onClicked: full.toggleCompact()

                        // Right-click returns to automatic switching
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: full.resetCompactToAuto()
                        }

                        // Small dot when the layout is pinned manually
                        Rectangle {
                            visible: !cfg.autoCompact
                            width: 6; height: 6; radius: 3
                            color: "#fbbf24"
                            anchors { top: parent.top; right: parent.right; margins: 1 }
                        }
                    }

                    GlassButton {
                        visible: !headerBar.narrow
                        iconName: "kstars_stars-symbolic"
                        active: cfg.glassEnabled
                        accentColor: "#a78bfa"
                        tooltip: cfg.glassEnabled ? app.t("Frosted Glass ON (Click for Classic)") : app.t("Enable Frosted Glass")
                        onClicked: cfg.glassEnabled = !cfg.glassEnabled
                    }

                    GlassButton {
                        id: transparencyBtn
                        visible: !headerBar.narrow
                        enabled: cfg.glassEnabled
                        opacity: enabled ? 1 : 0.4
                        iconName: "edit-opacity"
                        active: transparencyPopup.opened
                        accentColor: "#38bdf8"
                        tooltip: app.t("Content transparency") + ": " + cfg.contentTransparency + "%"
                        onClicked: full.openTransparency(transparencyBtn)
                    }

                    GlassButton {
                        iconName: app.poppedOut ? "window-pin-symbolic" : "window-new-symbolic"
                        active: app.poppedOut
                        tooltip: app.poppedOut ? app.t("Dock back into widget") : app.t("Pop out into floating window")
                        onClicked: app.togglePopout()
                    }

                    GlassButton {
                        iconName: "view-refresh-symbolic"
                        tooltip: app.t("Reload WhatsApp")
                        onClicked: app.reloadWeb()
                    }

                    GlassButton {
                        visible: !headerBar.narrow
                        iconName: "internet-web-browser-symbolic"
                        tooltip: app.t("Open in Browser")
                        onClicked: Qt.openUrlExternally("https://web.whatsapp.com")
                    }

                    GlassButton {
                        id: moreBtn
                        visible: headerBar.narrow
                        iconName: "overflow-menu-symbolic"
                        active: moreMenu.opened
                        tooltip: app.t("More")
                        onClicked: moreMenu.opened ? moreMenu.close() : moreMenu.popup(moreBtn, 0, moreBtn.height + 4)
                    }
                }

                QQC2.Menu {
                    id: moreMenu

                    QQC2.MenuItem {
                        text: app.t("Single-column mode")
                        icon.name: "smartphone-symbolic"
                        checkable: true
                        checked: full.isCompactLayout
                        onTriggered: full.toggleCompact()
                    }
                    QQC2.MenuItem {
                        text: app.t("Automatic layout by width")
                        icon.name: "view-refresh-symbolic"
                        checkable: true
                        checked: cfg.autoCompact
                        onTriggered: cfg.autoCompact ? (cfg.autoCompact = false, cfg.forceCompact = full.isCompactLayout) : full.resetCompactToAuto()
                    }
                    QQC2.MenuItem {
                        text: app.t("Frosted glass")
                        icon.name: "kstars_stars-symbolic"
                        checkable: true
                        checked: cfg.glassEnabled
                        onTriggered: cfg.glassEnabled = !cfg.glassEnabled
                    }
                    QQC2.MenuItem {
                        text: app.t("Content transparency") + "…  " + cfg.contentTransparency + "%"
                        icon.name: "edit-opacity"
                        enabled: cfg.glassEnabled
                        onTriggered: full.openTransparency(moreBtn)
                    }
                    QQC2.MenuSeparator {}
                    QQC2.MenuItem {
                        text: app.t("Open in Browser")
                        icon.name: "internet-web-browser-symbolic"
                        onTriggered: Qt.openUrlExternally("https://web.whatsapp.com")
                    }
                    QQC2.MenuItem {
                        text: app.t("Settings…")
                        icon.name: "configure"
                        onTriggered: Plasmoid.internalAction("configure").trigger()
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

                // Download / status toast (fades and slides in)
                Rectangle {
                    id: toast
                    z: 20
                    readonly property bool shown: full.toastShown
                    visible: opacity > 0
                    opacity: shown ? 1 : 0
                    anchors {
                        horizontalCenter: parent.horizontalCenter
                        bottom: parent.bottom
                        bottomMargin: shown ? 12 : 0
                    }
                    height: 32
                    radius: 16
                    width: Math.min(parent.width - 24, toastLbl.implicitWidth + 28)
                    color: Qt.rgba(0.08, 0.12, 0.22, 0.94)
                    border.width: 1
                    border.color: Qt.rgba(0.15, 0.83, 0.40, 0.65)

                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                    Behavior on anchors.bottomMargin { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }

                    Text {
                        id: toastLbl
                        anchors.centerIn: parent
                        text: full.toastText
                        color: "#ffffff"
                        font.pixelSize: 11
                        elide: Text.ElideMiddle
                        width: Math.min(implicitWidth, parent.width - 20)
                    }
                }
            }
        }
    }
}
