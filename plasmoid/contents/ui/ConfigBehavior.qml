import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    // Plasma passes every config key to every page; declare the ones this page does not edit.
    property var cfg_contentTransparency
    property var cfg_contentTransparencyDefault
    property var cfg_glassEnabled
    property var cfg_glassEnabledDefault
    property var cfg_glassOpacity
    property var cfg_glassOpacityDefault
    property var cfg_zoomFactor
    property var cfg_zoomFactorDefault
    property var cfg_showHeader
    property var cfg_showHeaderDefault
    property var cfg_showModePill
    property var cfg_showModePillDefault
    property var cfg_compactShowBadge
    property var cfg_compactShowBadgeDefault
    property var cfg_languageDefault
    property var cfg_autoCompactDefault
    property var cfg_compactThresholdDefault
    property var cfg_forceCompactDefault
    property var cfg_privacyBlurDefault
    property var cfg_muteNotificationsDefault
    property var cfg_profileNameDefault
    property var cfg_userAgentDefault

    property string cfg_language
    property alias cfg_autoCompact: autoCompactCheck.checked
    property alias cfg_compactThreshold: thresholdSpin.value
    property alias cfg_forceCompact: forceCompactCheck.checked
    property alias cfg_privacyBlur: privacyCheck.checked
    property alias cfg_muteNotifications: muteCheck.checked
    property alias cfg_profileName: profileField.text
    property alias cfg_userAgent: uaField.text

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: langCombo
            Kirigami.FormData.label: "اللغة / Language:"
            model: [
                { text: "تلقائي / Auto", value: "auto" },
                { text: "العربية / Arabic", value: "ar" },
                { text: "English", value: "en" }
            ]
            textRole: "text"
            currentIndex: cfg_language === "ar" ? 1 : (cfg_language === "en" ? 2 : 0)
            onActivated: cfg_language = model[currentIndex].value
        }

        QQC2.CheckBox {
            id: autoCompactCheck
            Kirigami.FormData.label: "الوضع المضغوط / Compact Mode:"
            text: "التحويل التلقائي لعمود واحد عند تضييق الويدجت / Auto single-column when narrow"
        }

        QQC2.SpinBox {
            id: thresholdSpin
            enabled: autoCompactCheck.checked
            Kirigami.FormData.label: "عرض التحويل (px) / Breakpoint:"
            from: 360
            to: 1000
            stepSize: 20
        }

        QQC2.CheckBox {
            id: forceCompactCheck
            enabled: !autoCompactCheck.checked
            text: "تفعيل وضع العمود الواحد دائمًا / Always use single-column layout"
        }

        QQC2.CheckBox {
            id: privacyCheck
            Kirigami.FormData.label: "الخصوصية / Privacy:"
            text: "تغبيش أسماء المحادثات والرسائل / Blur chat names & messages"
        }

        QQC2.CheckBox {
            id: muteCheck
            Kirigami.FormData.label: "الإشعارات / Notifications:"
            text: "كتم إشعارات سطح المكتب / Mute desktop notifications"
        }

        QQC2.TextField {
            id: profileField
            Kirigami.FormData.label: "اسم الجلسة / Profile Name:"
            Layout.preferredWidth: 240
            placeholderText: "WhatsGlassPlasmoid"
        }

        QQC2.TextField {
            id: uaField
            Kirigami.FormData.label: "User-Agent:"
            Layout.preferredWidth: 320
        }
    }
}
