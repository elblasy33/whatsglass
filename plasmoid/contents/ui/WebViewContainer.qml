import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtWebEngine
import org.kde.plasma.plasmoid
import "../code/inject.js" as Inject

Item {
    id: container

    property var app
    property bool compactEffective: false

    signal toastMessage(string msg)

    readonly property var cfg: Plasmoid.configuration
    property bool pageLoaded: false
    property var whatsProfile: null

    function applyWebStyle() {
        if (!pageLoaded) return
        const script = Inject.buildScript({
            glass: cfg.glassEnabled,
            opacity: cfg.glassOpacity,
            privacy: cfg.privacyBlur,
            compact: container.compactEffective,
            lang: app ? app.lang : "en"
        })
        webView.runJavaScript(script)
    }

    function reloadPage() {
        pageLoaded = false
        webView.reloadAndBypassCache()
    }

    onCompactEffectiveChanged: applyWebStyle()

    Connections {
        target: cfg
        function onGlassEnabledChanged() { container.applyWebStyle() }
        function onGlassOpacityChanged() { container.applyWebStyle() }
        function onPrivacyBlurChanged() { container.applyWebStyle() }
        function onLanguageChanged() { container.applyWebStyle() }
        function onUserAgentChanged() {
            if (container.whatsProfile && cfg.userAgent.length > 0) {
                container.whatsProfile.httpUserAgent = cfg.userAgent
            }
        }
    }

    WebEngineProfilePrototype {
        id: profileProto
        storageName: "WhatsGlassPlasmoid"
        httpCacheType: WebEngineProfile.DiskHttpCache
        persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies
        persistentPermissionsPolicy: WebEngineProfile.PersistentPermissionsPolicy.StoreOnDisk
    }

    Component.onCompleted: {
        const prof = profileProto.instance()
        prof.httpUserAgent = cfg.userAgent && cfg.userAgent.length > 0
            ? cfg.userAgent
            : "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36"
        container.whatsProfile = prof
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
            if (!cfg.muteNotifications) {
                notification.show()
            }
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
                container.pageLoaded = true
                container.applyWebStyle()
                reapplyTimer.restart()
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

    // Loading overlay
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Qt.rgba(0.06, 0.09, 0.17, 0.72)
        visible: webView.loading && webView.loadProgress < 85

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10

            QQC2.BusyIndicator {
                Layout.alignment: Qt.AlignHCenter
                running: parent.parent.visible
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: app.t("Connecting to WhatsApp…")
                color: "#eef2ff"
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
}
