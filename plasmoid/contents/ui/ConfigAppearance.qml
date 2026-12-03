import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    // Plasma passes every config key to every page; declare the ones this page does not edit.
    property var cfg_contentTransparencyDefault
    property var cfg_glassEnabledDefault
    property var cfg_glassOpacityDefault
    property var cfg_zoomFactorDefault
    property var cfg_showHeaderDefault
    property var cfg_showModePillDefault
    property var cfg_compactShowBadgeDefault
    property var cfg_language
    property var cfg_languageDefault
    property var cfg_autoCompact
    property var cfg_autoCompactDefault
    property var cfg_compactThreshold
    property var cfg_compactThresholdDefault
    property var cfg_forceCompact
    property var cfg_forceCompactDefault
    property var cfg_privacyBlur
    property var cfg_privacyBlurDefault
    property var cfg_muteNotifications
    property var cfg_muteNotificationsDefault
    property var cfg_profileName
    property var cfg_profileNameDefault
    property var cfg_userAgent
    property var cfg_userAgentDefault

    property alias cfg_glassEnabled: glassCheck.checked
    property alias cfg_glassOpacity: opacitySlider.value
    property alias cfg_zoomFactor: zoomSlider.value
    property alias cfg_contentTransparency: contentSlider.value
    property alias cfg_showHeader: headerCheck.checked
    property alias cfg_showModePill: modePillCheck.checked
    property alias cfg_compactShowBadge: badgeCheck.checked

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: glassCheck
            Kirigami.FormData.label: "المظهر الزجاجي / Frosted Glass:"
            text: "تفعيل الخلفية الزجاجية الشفافة / Enable frosted glass theme"
        }

        RowLayout {
            Kirigami.FormData.label: "شفافية الزجاج / Glass Tint:"
            enabled: glassCheck.checked
            QQC2.Slider {
                id: opacitySlider
                from: 0.25
                to: 0.95
                stepSize: 0.02
                Layout.preferredWidth: 180
            }
            QQC2.Label {
                text: Math.round(opacitySlider.value * 100) + "%"
                Layout.minimumWidth: 42
            }
        }

        RowLayout {
            Kirigami.FormData.label: "شفافية المحتوى / Content Transparency:"
            enabled: glassCheck.checked
            QQC2.Slider {
                id: contentSlider
                from: 0
                to: 95
                stepSize: 1
                Layout.preferredWidth: 180
            }
            QQC2.Label {
                text: Math.round(contentSlider.value) + "%"
                Layout.minimumWidth: 42
            }
        }

        RowLayout {
            Kirigami.FormData.label: "التكبير / Zoom:"
            QQC2.Slider {
                id: zoomSlider
                from: 0.70
                to: 1.40
                stepSize: 0.05
                Layout.preferredWidth: 180
            }
            QQC2.Label {
                text: Math.round(zoomSlider.value * 100) + "%"
                Layout.minimumWidth: 42
            }
        }

        QQC2.CheckBox {
            id: headerCheck
            Kirigami.FormData.label: "الشريط العلوي / Header Bar:"
            text: "إظهار شريط التحكم العلوي / Show top control bar"
        }

        QQC2.CheckBox {
            id: modePillCheck
            enabled: headerCheck.checked
            text: "إظهار شارة الوضع / Show mode badge"
        }

        QQC2.CheckBox {
            id: badgeCheck
            Kirigami.FormData.label: "اللوحة / Panel Icon:"
            text: "إظهار عدّاد الرسائل غير المقروءة / Show unread count badge"
        }
    }
}
