import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtWebEngine

Window {
    id: root
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint
    title: "WhatsGlass"

    property bool settingsOpen: false
    property string toastText: ""
    property bool toastClickable: false
    property var pendingNotification: null
    property bool pageLoaded: false

    readonly property bool effectiveCompact: controller.autoCompact
                                             ? (root.width / Math.max(0.1, controller.zoomFactor) < 660)
                                             : controller.compactMode

    readonly property bool isCurrentlyFloating: controller.floatingMode || controller.elevated

    function showToast(msg, clickable) {
        toastText = msg
        toastClickable = !!clickable
        toastTimer.restart()
    }

    function applyWebStyle() {
        if (!pageLoaded) return
        const payload = JSON.stringify({
            glass: controller.glassEnabled,
            opacity: controller.glassOpacity,
            privacy: controller.privacyBlur,
            compact: root.effectiveCompact
        })
        const script = controller.injectScriptSource()
            + "\nif (window.__whatsGlass) { window.__whatsGlass.apply(" + payload + "); }"
        webView.runJavaScript(script)
    }

    Timer {
        id: toastTimer
        interval: 3400
        onTriggered: {
            root.toastText = ""
            root.toastClickable = false
        }
    }

    Connections {
        target: controller
        function onGlassEnabledChanged() { root.applyWebStyle() }
        function onGlassOpacityChanged() { root.applyWebStyle() }
        function onPrivacyBlurChanged() { root.applyWebStyle() }
        function onCompactModeChanged() { root.applyWebStyle() }
        function onAutoCompactChanged() { root.applyWebStyle() }
        function onReloadRequested() {
            root.pageLoaded = false
            webView.reloadAndBypassCache()
        }
        function onToastRequested(msg) { root.showToast(msg, false) }
        function onNotificationActivated() {
            if (root.pendingNotification) {
                try {
                    root.pendingNotification.click()
                } catch (e) {}
                root.pendingNotification = null
            }
        }
    }

    onEffectiveCompactChanged: applyWebStyle()

    // Persistent WhatsApp Web profile via Qt 6.9+ WebEngineProfilePrototype (scan QR once)
    WebEngineProfilePrototype {
        id: profileProto
        storageName: "WhatsGlassProfile"
        persistentStoragePath: controller.storagePath
        cachePath: controller.cachePath
        httpCacheType: WebEngineProfile.DiskHttpCache
        persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies
        persistentPermissionsPolicy: WebEngineProfile.PersistentPermissionsPolicy.StoreOnDisk
    }

    property var whatsProfile: null

    Component.onCompleted: {
        const prof = profileProto.instance()
        prof.downloadPath = controller.downloadPath
        prof.httpUserAgent = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36"
        root.whatsProfile = prof
        webView.profile = prof
        webView.url = "https://web.whatsapp.com"
    }

    Connections {
        target: root.whatsProfile
        ignoreUnknownSignals: true
        function onDownloadRequested(download) {
            download.accept()
            root.showToast("Downloading: " + download.downloadFileName, true)
        }
        function onDownloadFinished(download) {
            root.showToast("Saved: " + download.downloadFileName + "  (Open Downloads)", true)
        }
        function onPresentNotification(notification) {
            root.pendingNotification = notification
            notification.show()
            controller.showNotification(notification.title, notification.message)
        }
    }

    // Outer frosted glass card (Aurora Waves aesthetic)
    Rectangle {
        id: glassCard
        anchors.fill: parent
        radius: 20
        clip: true
        color: controller.glassEnabled
               ? Qt.rgba(0.07, 0.10, 0.20, Math.min(0.88, controller.glassOpacity * 0.72))
               : "#111b21"
        border.width: 1
        border.color: root.isCurrentlyFloating
                      ? Qt.rgba(0.20, 0.88, 0.52, 0.42)
                      : Qt.rgba(1, 1, 1, controller.glassEnabled ? 0.20 : 0.12)

        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }

        // Subtle upper glass reflection sheen (matches Aurora Waves)
        Rectangle {
            visible: controller.glassEnabled
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 1
            }
            height: 110
            radius: 19
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.11) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 1
            spacing: 0

            // =====================================================
            //  DRAGGABLE HEADER BAR
            // =====================================================
            Item {
                id: headerBar
                Layout.fillWidth: true
                Layout.preferredHeight: 42

                // Drag area behind controls to move widget smoothly on desktop
                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real pressX: 0
                    property real pressY: 0

                    onPressed: (mouse) => {
                        pressX = mouse.x
                        pressY = mouse.y
                    }
                    onPositionChanged: (mouse) => {
                        if (pressed) {
                            const dx = Math.round(mouse.x - pressX)
                            const dy = Math.round(mouse.y - pressY)
                            if (dx !== 0 || dy !== 0) {
                                controller.moveBy(dx, dy)
                            }
                        }
                    }
                    onReleased: controller.commitGeometry()
                    onDoubleClicked: {
                        // Double-click header toggles between Compact Card & Wide Desktop view
                        if (root.width < 680) {
                            controller.setPresetSize(940, Math.max(root.height, 700))
                        } else {
                            controller.setPresetSize(410, root.height)
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 6

                    // Glowing emerald logo dot
                    Rectangle {
                        width: 11
                        height: 11
                        radius: 6
                        color: "#25d366"
                        border.width: 1.5
                        border.color: Qt.rgba(1, 1, 1, 0.65)
                    }

                    Text {
                        text: "WhatsGlass"
                        color: "#ffffff"
                        font.pixelSize: 13
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    // Mode pill indicator
                    Rectangle {
                        visible: root.width >= 390
                        height: 18
                        radius: 9
                        implicitWidth: modeLabel.implicitWidth + 12
                        color: root.isCurrentlyFloating
                               ? Qt.rgba(0.15, 0.83, 0.40, 0.22)
                               : Qt.rgba(1, 1, 1, 0.09)
                        border.width: 1
                        border.color: root.isCurrentlyFloating
                                      ? Qt.rgba(0.15, 0.83, 0.40, 0.55)
                                      : Qt.rgba(1, 1, 1, 0.14)

                        Text {
                            id: modeLabel
                            anchors.centerIn: parent
                            text: root.isCurrentlyFloating ? "Float" : "Desktop"
                            color: root.isCurrentlyFloating ? "#7bf5a8" : Qt.rgba(1, 1, 1, 0.72)
                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }
                    }

                    // Unread badge pill
                    Rectangle {
                        visible: controller.unreadCount > 0
                        height: 18
                        radius: 9
                        implicitWidth: Math.max(20, unreadTxt.implicitWidth + 10)
                        color: "#ff3b5c"

                        Text {
                            id: unreadTxt
                            anchors.centerIn: parent
                            text: controller.unreadCount > 99 ? "99+" : controller.unreadCount
                            color: "#ffffff"
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // 1. Toggle Desktop Pinned <-> Floating Overlay
                    GlassButton {
                        iconText: root.isCurrentlyFloating ? "⬆" : "📌"
                        active: root.isCurrentlyFloating
                        tooltip: root.isCurrentlyFloating
                                 ? "Floating Overlay (Click to pin on Desktop)"
                                 : "Pinned on Desktop (Click to float above windows)"
                        onClicked: {
                            if (root.isCurrentlyFloating) {
                                controller.pinToDesktop()
                                root.showToast("Pinned to Desktop", false)
                            } else {
                                controller.showFloating()
                                root.showToast("Floating Above Windows", false)
                            }
                        }
                    }

                    // 2. Toggle Privacy Blur
                    GlassButton {
                        iconText: controller.privacyBlur ? "🙈" : "👁"
                        active: controller.privacyBlur
                        accentColor: "#f59e0b"
                        tooltip: controller.privacyBlur ? "Privacy Blur ON (Click to reveal)" : "Enable Privacy Blur"
                        onClicked: controller.privacyBlur = !controller.privacyBlur
                    }

                    // 3. Toggle Compact <-> Wide size
                    GlassButton {
                        iconText: root.width < 660 ? "⬌" : "◫"
                        active: root.width >= 660
                        accentColor: "#38bdf8"
                        tooltip: root.width < 660 ? "Expand to Wide Two-Pane View" : "Shrink to Compact Widget"
                        onClicked: {
                            if (root.width < 660) {
                                controller.setPresetSize(940, Math.max(root.height, 700))
                            } else {
                                controller.setPresetSize(410, root.height)
                            }
                        }
                    }

                    // 4. Toggle Glass / Classic theme
                    GlassButton {
                        iconText: "✦"
                        active: controller.glassEnabled
                        accentColor: "#a78bfa"
                        tooltip: controller.glassEnabled ? "Frosted Glass ON (Click for Classic)" : "Enable Frosted Glass"
                        onClicked: controller.glassEnabled = !controller.glassEnabled
                    }

                    // 5. Reload WhatsApp
                    GlassButton {
                        iconText: "↻"
                        tooltip: "Reload WhatsApp"
                        onClicked: controller.requestReload()
                    }

                    // 6. Settings Drawer
                    GlassButton {
                        iconText: "⚙"
                        active: root.settingsOpen
                        accentColor: "#38bdf8"
                        tooltip: "Settings"
                        onClicked: root.settingsOpen = !root.settingsOpen
                    }

                    // 6. Hide to Tray / Drop to Desktop
                    GlassButton {
                        iconText: "—"
                        tooltip: root.isCurrentlyFloating ? "Hide / Return (Meta+W)" : "Hide to System Tray"
                        onClicked: controller.hideToTray()
                    }
                }

                // Subtle divider line below header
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
            //  WHATSAPP WEB ENGINE CONTAINER
            // =====================================================
            Item {
                id: webContainer
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                Layout.bottomMargin: 8
                clip: true

                WebEngineView {
                    id: webView
                    anchors.fill: parent
                    backgroundColor: controller.glassEnabled ? "transparent" : "#111b21"
                    zoomFactor: controller.zoomFactor

                    settings.javascriptCanAccessClipboard: true
                    settings.javascriptCanPaste: true
                    settings.localStorageEnabled: true
                    settings.playbackRequiresUserGesture: false
                    settings.pluginsEnabled: false
                    settings.fullScreenSupportEnabled: true
                    settings.allowRunningInsecureContent: false

                    onTitleChanged: {
                        const match = title.match(/^\((\d+)\)/)
                        controller.unreadCount = match ? parseInt(match[1], 10) : 0
                    }

                    onLoadingChanged: (loadRequest) => {
                        if (loadRequest.status === WebEngineView.LoadSucceededStatus) {
                            root.pageLoaded = true
                            root.applyWebStyle()
                            // Re-apply shortly after React finishes hydrating
                            reapplyTimer.restart()
                        }
                    }

                    onPermissionRequested: (permission) => {
                        // Grant mic (voice notes), camera, notifications & clipboard on WhatsApp Web
                        const originStr = permission.origin.toString()
                        if (originStr.indexOf("whatsapp.com") !== -1) {
                            permission.grant()
                        } else {
                            permission.deny()
                        }
                    }

                    onNewWindowRequested: (request) => {
                        controller.openExternalUrl(request.requestedUrl)
                    }
                }

                Timer {
                    id: reapplyTimer
                    interval: 1200
                    onTriggered: root.applyWebStyle()
                }

                // Clean glass loading overlay while WhatsApp Web connects
                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: Qt.rgba(0.06, 0.09, 0.17, 0.72)
                    visible: webView.loading && webView.loadProgress < 85

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 12

                        BusyIndicator {
                            Layout.alignment: Qt.AlignHCenter
                            running: parent.parent.visible
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Connecting to WhatsApp…"
                            color: Qt.rgba(1, 1, 1, 0.85)
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: webView.loadProgress + "%"
                            color: "#25d366"
                            font.pixelSize: 11
                            font.bold: true
                        }
                    }
                }

                // Settings slide-over card
                SettingsSheet {
                    id: settingsSheet
                    open: root.settingsOpen
                    anchors {
                        top: parent.top
                        right: parent.right
                        left: parent.width < 430 ? parent.left : undefined
                        margins: 8
                    }
                    width: Math.min(350, parent.width - 16)
                    height: Math.min(490, parent.height - 16)
                    onCloseRequested: root.settingsOpen = false
                }

                // Floating Toast banner
                Rectangle {
                    visible: root.toastText.length > 0
                    anchors {
                        horizontalCenter: parent.horizontalCenter
                        bottom: parent.bottom
                        bottomMargin: 12
                    }
                    height: 32
                    radius: 16
                    width: Math.min(parent.width - 24, toastLabel.implicitWidth + 28)
                    color: Qt.rgba(0.08, 0.12, 0.22, 0.92)
                    border.width: 1
                    border.color: Qt.rgba(0.15, 0.83, 0.40, 0.65)

                    Text {
                        id: toastLabel
                        anchors.centerIn: parent
                        text: root.toastText
                        color: "#ffffff"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, parent.width - 20)
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: root.toastClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (root.toastClickable) {
                                controller.openDownloadsFolder()
                            }
                            root.toastText = ""
                        }
                    }
                }
            }
        }

        // =========================================================
        //  INTERACTIVE EDGE & CORNER RESIZE HANDLES
        // =========================================================
        // Right edge resize
        MouseArea {
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right; topMargin: 42; bottomMargin: 16 }
            width: 7
            cursorShape: Qt.SizeHorCursor
            property real startX: 0
            onPressed: (m) => { startX = m.x }
            onPositionChanged: (m) => {
                if (pressed) controller.resizeBy(Math.round(m.x - startX), 0, true, true)
            }
            onReleased: controller.commitGeometry()
        }

        // Left edge resize
        MouseArea {
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left; topMargin: 42; bottomMargin: 16 }
            width: 7
            cursorShape: Qt.SizeHorCursor
            property real startX: 0
            onPressed: (m) => { startX = m.x }
            onPositionChanged: (m) => {
                if (pressed) controller.resizeBy(-Math.round(m.x - startX), 0, false, true)
            }
            onReleased: controller.commitGeometry()
        }

        // Bottom edge resize
        MouseArea {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 16; rightMargin: 16 }
            height: 7
            cursorShape: Qt.SizeVerCursor
            property real startY: 0
            onPressed: (m) => { startY = m.y }
            onPositionChanged: (m) => {
                if (pressed) controller.resizeBy(0, Math.round(m.y - startY), true, true)
            }
            onReleased: controller.commitGeometry()
        }

        // Bottom-right corner resize grip
        MouseArea {
            anchors { right: parent.right; bottom: parent.bottom }
            width: 18
            height: 18
            cursorShape: Qt.SizeFDiagCursor
            property real startX: 0
            property real startY: 0
            onPressed: (m) => { startX = m.x; startY = m.y }
            onPositionChanged: (m) => {
                if (pressed) controller.resizeBy(Math.round(m.x - startX), Math.round(m.y - startY), true, true)
            }
            onReleased: controller.commitGeometry()

            // Subtle visual corner grip dots
            Canvas {
                anchors.fill: parent
                anchors.margins: 4
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.fillStyle = "rgba(255,255,255,0.32)"
                    ctx.beginPath()
                    ctx.arc(width - 2, height - 2, 1.3, 0, Math.PI * 2)
                    ctx.arc(width - 6, height - 2, 1.3, 0, Math.PI * 2)
                    ctx.arc(width - 2, height - 6, 1.3, 0, Math.PI * 2)
                    ctx.fill()
                }
            }
        }

        // Bottom-left corner resize grip
        MouseArea {
            anchors { left: parent.left; bottom: parent.bottom }
            width: 18
            height: 18
            cursorShape: Qt.SizeBDiagCursor
            property real startX: 0
            property real startY: 0
            onPressed: (m) => { startX = m.x; startY = m.y }
            onPositionChanged: (m) => {
                if (pressed) controller.resizeBy(-Math.round(m.x - startX), Math.round(m.y - startY), false, true)
            }
            onReleased: controller.commitGeometry()
        }
    }
}
