import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "../code/i18n.js" as I18n

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration
    readonly property string lang: I18n.resolve(cfg.language, Qt.locale().name)
    readonly property bool rtl: lang === "ar"
    function t(s) { return I18n.tr(lang, s) }

    property int unreadCount: 0
    property bool poppedOut: false
    property Item dockTarget: null
    property real activeWidth: 420
    readonly property bool webEngineMissing: webLoader.status === Loader.Error

    // Compare in CSS pixels: WhatsApp lays out at width / zoom, not at the item width.
    readonly property bool effectiveCompact: cfg.autoCompact
                                             ? (activeWidth / Math.max(0.1, cfg.zoomFactor) < cfg.compactThreshold)
                                             : cfg.forceCompact

    // Plasma widget integration (Desktop + Panel + Edit Mode)
    Plasmoid.icon: Qt.resolvedUrl("../images/whatsglass.svg")
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    Plasmoid.status: unreadCount > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    toolTipMainText: t("WhatsGlass")
    toolTipSubText: unreadCount > 0
                    ? unreadCount + " " + t(unreadCount === 1 ? "unread message" : "unread messages")
                    : t("No unread messages")

    switchWidth: Kirigami.Units.gridUnit * 16
    switchHeight: Kirigami.Units.gridUnit * 20

    compactRepresentation: CompactView { app: root }
    fullRepresentation: FullView { id: fullViewItem; app: root }

    function reloadWeb() {
        if (webLoader.item) {
            webLoader.item.reloadPage()
        }
    }

    // Bring WhatsApp to the front: the floating window if popped out,
    // otherwise expand the widget (panel popup).
    function activateWidget() {
        if (poppedOut) {
            floatWindow.show()
            floatWindow.raise()
            floatWindow.requestActivate()
        } else {
            root.expanded = true
        }
    }

    function togglePopout() {
        poppedOut = !poppedOut
        if (poppedOut) {
            floatWindow.show()
            floatWindow.raise()
            floatWindow.requestActivate()
        } else {
            floatWindow.hide()
        }
        reparentWebHost()
    }

    function reparentWebHost() {
        const target = poppedOut ? floatSlot : dockTarget
        if (target && webHost.parent !== target) {
            webHost.parent = target
            webHost.anchors.fill = target
            activeWidth = target.width > 0 ? target.width : 420
        }
    }

    onDockTargetChanged: reparentWebHost()

    // Single persistent WebEngineView instance reparented seamlessly between Desktop Widget & Floating Window
    Item {
        id: webHost
        visible: parent !== null && !root.webEngineMissing

        Loader {
            id: webLoader
            anchors.fill: parent
            source: Qt.resolvedUrl("WebViewContainer.qml")
            onLoaded: {
                item.app = root
                item.compactEffective = Qt.binding(function() { return root.effectiveCompact })
                item.toastMessage.connect(function(msg) {
                    if (root.fullRepresentationItem && root.fullRepresentationItem.showToast) {
                        root.fullRepresentationItem.showToast(msg)
                    }
                })
                root.reparentWebHost()
            }
        }
    }

    // Pop-out Floating Window (stays above apps on demand)
    Window {
        id: floatWindow
        width: 920
        height: 700
        minimumWidth: 360
        minimumHeight: 460
        visible: false
        title: root.t("WhatsGlass") + (root.unreadCount > 0 ? " (" + root.unreadCount + ")" : "")
        color: cfg.glassEnabled ? "#101626" : "#111b21"

        onClosing: (close) => {
            close.accepted = false
            root.poppedOut = false
            floatWindow.hide()
            root.reparentWebHost()
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Slim floating toolbar
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                color: Qt.rgba(0.08, 0.11, 0.20, 0.96)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 6

                    Rectangle { width: 10; height: 10; radius: 5; color: "#25d366" }
                    Text {
                        text: root.t("WhatsGlass")
                        color: "#ffffff"
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Item { Layout.fillWidth: true }

                    GlassButton {
                        iconName: cfg.privacyBlur ? "view-hidden-symbolic" : "view-visible-symbolic"
                        active: cfg.privacyBlur
                        accentColor: "#f59e0b"
                        tooltip: root.t("Enable Privacy Blur")
                        onClicked: cfg.privacyBlur = !cfg.privacyBlur
                    }
                    GlassButton {
                        iconName: "view-refresh-symbolic"
                        tooltip: root.t("Reload WhatsApp")
                        onClicked: root.reloadWeb()
                    }
                    GlassButton {
                        iconName: "window-pin-symbolic"
                        tooltip: root.t("Dock back into widget")
                        onClicked: root.togglePopout()
                    }
                }
            }

            Item {
                id: floatSlot
                Layout.fillWidth: true
                Layout.fillHeight: true
                onWidthChanged: {
                    if (root.poppedOut) root.activeWidth = width
                }
            }
        }
    }
}
