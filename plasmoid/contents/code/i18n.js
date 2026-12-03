.pragma library

function resolve(pref, localeName) {
    if (pref === "ar" || pref === "en") return pref
    if (localeName && localeName.toLowerCase().indexOf("ar") === 0) return "ar"
    return "en"
}

var AR = {
    "WhatsGlass": "واتس جلاس",
    "Desktop": "سطح المكتب",
    "Popup": "نافذة سريعة",
    "Float": "عائم",
    "Connecting to WhatsApp…": "جاري الاتصال بواتساب…",
    "Privacy Blur ON (Click to reveal)": "تغبيش الخصوصية مُفعّل (اضغط للإظهار)",
    "Enable Privacy Blur": "تفعيل تغبيش الخصوصية",
    "Frosted Glass ON (Click for Classic)": "الوضع الزجاجي مُفعّل (اضغط للكلاسيكي)",
    "Enable Frosted Glass": "تفعيل الوضع الزجاجي",
    "Compact Mode ON": "وضع العمود الواحد مُفعّل",
    "Toggle Compact Single-Column Mode": "تبديل وضع العمود الواحد",
    "Pop out into floating window": "فتح في نافذة عائمة مستقلة",
    "Dock back into widget": "إعادة داخل الويدجت",
    "Reload WhatsApp": "تحديث واتساب",
    "Open in Browser": "فتح في المتصفح",
    "unread message": "رسالة غير مقروءة",
    "unread messages": "رسائل غير مقروءة",
    "No unread messages": "لا توجد رسائل غير مقروءة",
    "Popped out to floating window": "مفتوح في نافذة عائمة",
    "Return to Widget": "رجوع للويدجت",
    "QtWebEngine module not found": "مكتبة QtWebEngine غير مثبّتة",
    "Install Qt6 WebEngine to run WhatsGlass inside KDE Plasma:": "ثبّت حزمة Qt6 WebEngine لتشغيل واتس جلاس داخل بلازما:",
    "Saved to Downloads:": "تم الحفظ في التنزيلات:",
    "Downloading:": "جاري التحميل:",
    "More": "المزيد",
    "Single-column mode": "وضع العمود الواحد",
    "Frosted glass": "المظهر الزجاجي",
    "Settings…": "الإعدادات…",
    "Can't reach WhatsApp": "تعذّر الوصول إلى واتساب",
    "Check your internet connection. Retrying automatically…": "تحقق من اتصال الإنترنت. جارٍ إعادة المحاولة تلقائيًا…",
    "Retry now": "إعادة المحاولة الآن",
    "Open": "فتح",
    "Reply": "رد",
    "Write a reply…": "اكتب ردًا…",
    "Send": "إرسال",
    "Automatic layout by width": "تبديل تلقائي حسب العرض",
    "Content transparency": "شفافية المحتوى",
    "Solid": "معتم",
    "See-through": "شفاف",
    "Reset": "افتراضي",
    "Manual (right-click for automatic)": "يدوي (كليك يمين للرجوع للتلقائي)",
    "Reply sent to": "تم إرسال الرد إلى",
    "Couldn't send the reply — opened the chat instead": "تعذّر إرسال الرد — تم فتح المحادثة بدلًا من ذلك"
}

function tr(lang, key) {
    if (lang === "ar" && AR[key]) return AR[key]
    return key
}
