import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtWebEngine
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.notification
import "../code/inject.js" as Inject

Item {
    id: container

    property var app
    property bool compactEffective: false

    signal toastMessage(string msg)

    readonly property var cfg: Plasmoid.configuration
    property bool pageLoaded: false
    property bool loadFailed: false
    property string loadErrorText: ""
    property var whatsProfile: null

    function applyWebStyle() {
        if (!pageLoaded) return
        const script = Inject.buildScript({
            glass: cfg.glassEnabled,
            opacity: 1 - Math.max(0, Math.min(95, cfg.contentTransparency)) / 100,
            privacy: cfg.privacyBlur,
            compact: container.compactEffective,
            lang: app ? app.lang : "en"
        })
        webView.runJavaScript(script)
    }

    // ---------------------------------------------------------------
    //  Native KDE notifications for WhatsApp Web notifications
    //  (QtWebEngine only informs the page; displaying them is ours to do).
    // ---------------------------------------------------------------
    readonly property string notificationIcon: Qt.resolvedUrl("../images/whatsglass.svg").toString().replace("file://", "")

    function showDesktopNotification(webNotification) {
        const kn = desktopNotificationComponent.createObject(container, {
            title: webNotification.title,
            text: webNotification.message,
            webNotification: webNotification
        })
        if (!kn) {
            return
        }
        webNotification.closed.connect(function() { if (kn) kn.close() })
        kn.sendEvent()
        webNotification.show()
    }

    function quickReply(webNotification, chatTitle, text) {
        if (!text || text.trim().length === 0) {
            return
        }
        webNotification.click()
        const call = "window.__whatsGlass && window.__whatsGlass.sendReply("
                     + JSON.stringify(chatTitle) + ", " + JSON.stringify(text) + ")"
        webView.runJavaScript(call)
        replyCheck.chatTitle = chatTitle
        replyCheck.restart()
    }

    // Reads back the quick-reply result; on any failure open the chat instead,
    // so the user never silently loses a reply.
    Timer {
        id: replyCheck
        property string chatTitle: ""
        interval: 7000
        onTriggered: webView.runJavaScript("window.__whatsGlass ? window.__whatsGlass.lastReplyStatus : ''", function(status) {
            if (status === "sent") {
                container.toastMessage(app.t("Reply sent to") + " " + chatTitle)
            } else {
                container.toastMessage(app.t("Couldn't send the reply — opened the chat instead"))
                app.activateWidget()
            }
        })
    }

    Component {
        id: desktopNotificationComponent
        Notification {
            id: kn
            property var webNotification
            componentName: "plasma_workspace"
            eventId: "notification"
            iconName: container.notificationIcon
            autoDelete: true
            urgency: Notification.HighUrgency
            // Show "WhatsGlass" instead of "System Notifications" as the source.
            hints: ({ "x-kde-display-appname": app.t("WhatsGlass") })

            defaultAction: NotificationAction {
                label: app.t("Open")
                onActivated: {
                    if (kn.webNotification) kn.webNotification.click()
                    app.activateWidget()
                }
            }

            // replyAction is a read-only, lazily created group: configure it in place.
            replyAction.label: app.t("Reply")
            replyAction.placeholderText: app.t("Write a reply…")
            replyAction.submitButtonText: app.t("Send")
            replyAction.submitButtonIconName: "document-send"
            replyAction.fallbackBehavior: NotificationReplyAction.UseRegularAction

            property Connections replyConnections: Connections {
                target: kn.replyAction
                function onReplied(text) {
                    container.quickReply(kn.webNotification, kn.title, text)
                }
                function onActivated() {
                    // Notification server without inline replies: just open the chat.
                    if (kn.webNotification) kn.webNotification.click()
                    app.activateWidget()
                }
            }
        }
    }

    function reloadPage() {
        pageLoaded = false
        loadFailed = false
        if (webView.url.toString().indexOf("web.whatsapp.com") === -1) {
            webView.url = "https://web.whatsapp.com"
        } else {
            webView.reloadAndBypassCache()
        }
    }

    onCompactEffectiveChanged: applyWebStyle()

    Connections {
        target: cfg
        function onGlassEnabledChanged() { container.applyWebStyle() }
        function onContentTransparencyChanged() { container.applyWebStyle() }
        function onPrivacyBlurChanged() { container.applyWebStyle() }
        function onLanguageChanged() { container.applyWebStyle() }
        function onUserAgentChanged() { container.applyUserAgent() }
    }

    // Created with plain initial values: storageName is write-once, and a binding
    // to the configuration would re-evaluate (and warn) while Plasma loads it.
    Component {
        id: profileProtoComponent
        WebEngineProfilePrototype {
            httpCacheType: WebEngineProfile.DiskHttpCache
            persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies
            persistentPermissionsPolicy: WebEngineProfile.PersistentPermissionsPolicy.StoreOnDisk
        }
    }

    readonly property string defaultUserAgent: "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36"

    function applyUserAgent() {
        if (!container.whatsProfile) return
        const ua = cfg.userAgent && cfg.userAgent.length > 0 ? cfg.userAgent : defaultUserAgent
        if (container.whatsProfile.httpUserAgent !== ua) {
            container.whatsProfile.httpUserAgent = ua
        }
    }

    // Self-heal: if a page was ever loaded before the Chrome user agent applied
    // (seen when the widget is first added), WhatsApp answers with its
    // "works with Google Chrome 100+" page. Re-apply the UA and reload.
    property int unsupportedRetries: 0
    Timer {
        id: unsupportedCheck
        interval: 2500
        onTriggered: webView.runJavaScript(
            "!document.getElementById('side') && !document.querySelector('[data-testid=\"link-device-qr-code\"]')"
            + " && !!document.querySelector('a[href*=\"google.com/chrome\"], a[href*=\"chrome\"]')",
            function(unsupported) {
                if (unsupported && container.unsupportedRetries < 2) {
                    container.unsupportedRetries++
                    container.applyUserAgent()
                    container.reloadPage()
                } else if (!unsupported) {
                    container.unsupportedRetries = 0
                }
            })
    }

    Component.onCompleted: {
        // Changing the profile name takes effect after Plasma restarts.
        const storage = cfg.profileName && cfg.profileName.length > 0 ? cfg.profileName : "WhatsGlassPlasmoid"
        const proto = profileProtoComponent.createObject(container, { storageName: storage })
        const prof = proto.instance()
        container.whatsProfile = prof
        container.applyUserAgent()
        webView.profile = prof
        webView.url = "https://web.whatsapp.com"
    }

    Connections {
        target: container.whatsProfile
        ignoreUnknownSignals: true
        function onDownloadRequested(download) {
            download.accept()
            container.toastMessage(app.t("Downloading:") + " " + download.downloadFileName)
        }
        function onDownloadFinished(download) {
            container.toastMessage(app.t("Saved to Downloads:") + " " + download.downloadFileName)
        }
        function onPresentNotification(notification) {
            if (cfg.muteNotifications) {
                return
            }
            container.showDesktopNotification(notification)
        }
    }

    WebEngineView {
        id: webView
        anchors.fill: parent
        backgroundColor: cfg.glassEnabled ? "transparent" : "#111b21"
        zoomFactor: cfg.zoomFactor

        settings.javascriptCanAccessClipboard: true
        settings.javascriptCanPaste: true
        settings.localStorageEnabled: true
        settings.playbackRequiresUserGesture: false
        settings.pluginsEnabled: false
        settings.fullScreenSupportEnabled: true
        settings.allowRunningInsecureContent: false

        onTitleChanged: {
            const match = title.match(/^\((\d+)\)/)
            app.unreadCount = match ? parseInt(match[1], 10) : 0
        }

        onLoadingChanged: (loadRequest) => {
            if (loadRequest.status === WebEngineView.LoadSucceededStatus) {
                container.loadFailed = false
                container.pageLoaded = true
                container.applyWebStyle()
                reapplyTimer.restart()
                unsupportedCheck.restart()
            } else if (loadRequest.status === WebEngineView.LoadFailedStatus
                       && loadRequest.errorDomain !== WebEngineView.NoErrorDomain
                       && loadRequest.errorCode !== -3 /* ERR_ABORTED: user navigation */) {
                container.loadFailed = true
                container.loadErrorText = loadRequest.errorString
                retryTimer.restart()
            }
        }

        onPermissionRequested: (permission) => {
            const originStr = permission.origin.toString()
            if (originStr.indexOf("whatsapp.com") !== -1) {
                permission.grant()
            } else {
                permission.deny()
            }
        }

        onNewWindowRequested: (request) => {
            Qt.openUrlExternally(request.requestedUrl)
        }
    }

    Timer {
        id: reapplyTimer
        interval: 1200
        onTriggered: container.applyWebStyle()
    }

    // Retry automatically while offline / after a failed load
    Timer {
        id: retryTimer
        interval: 15000
        repeat: true
        running: container.loadFailed
        onTriggered: container.reloadPage()
    }

    // Loading overlay
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Qt.rgba(0.06, 0.09, 0.17, 0.78)
        visible: opacity > 0
        opacity: webView.loading && webView.loadProgress < 85 && !container.loadFailed ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }

        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 220)
            spacing: Kirigami.Units.largeSpacing

            Image {
                Layout.alignment: Qt.AlignHCenter
                source: Qt.resolvedUrl("../images/whatsglass.svg")
                sourceSize: Qt.size(56, 56)
                SequentialAnimation on scale {
                    running: parent.parent.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 1.0; to: 1.08; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1.08; to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: app.t("Connecting to WhatsApp…")
                color: "#eef2ff"
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            // Slim progress track
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Qt.rgba(1, 1, 1, 0.12)
                Rectangle {
                    width: parent.width * Math.max(0.05, webView.loadProgress / 100)
                    height: parent.height
                    radius: 2
                    color: "#25d366"
                    Behavior on width { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                }
            }
        }
    }

    // Connection error card
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Qt.rgba(0.06, 0.09, 0.17, 0.92)
        visible: container.loadFailed

        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(parent.width - 40, 300)
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Kirigami.Units.iconSizes.large
                implicitHeight: implicitWidth
                source: "network-disconnect-symbolic"
                isMask: true
                color: "#fbbf24"
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: app.t("Can't reach WhatsApp")
                color: "#ffffff"
                font.pixelSize: 14
                font.bold: true
                wrapMode: Text.WordWrap
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: app.t("Check your internet connection. Retrying automatically…")
                color: Qt.rgba(1, 1, 1, 0.72)
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                visible: container.loadErrorText.length > 0
                text: container.loadErrorText
                color: Qt.rgba(1, 1, 1, 0.42)
                font.pixelSize: 10
                font.family: "monospace"
                elide: Text.ElideRight
            }
            QQC2.Button {
                Layout.alignment: Qt.AlignHCenter
                text: app.t("Retry now")
                icon.name: "view-refresh"
                onClicked: container.reloadPage()
            }
        }
    }
}
