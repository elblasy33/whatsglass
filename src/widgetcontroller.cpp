#include "widgetcontroller.h"
#include "layershell_bridge.h"

#include <QApplication>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFont>
#include <QGuiApplication>
#include <QPainter>
#include <QPainterPath>
#include <QRegion>
#include <QScreen>
#include <QStandardPaths>
#include <QTextStream>
#include <QTimer>

#include <KGlobalAccel>
#include <KNotification>
#include <KWindowEffects>

namespace {
constexpr int kMinWidth = 340;
constexpr int kMaxWidth = 1480;
constexpr int kMinHeight = 420;
constexpr int kMaxHeight = 1100;
constexpr int kDefaultWidth = 410;
constexpr int kDefaultHeight = 720;
constexpr int kCornerRadius = 20;
} // namespace

WidgetController::WidgetController(QObject *parent)
    : QObject(parent)
    , m_settings(QStringLiteral("whatsglass"), QStringLiteral("whatsglass"))
{
    m_floatingMode = m_settings.value(QStringLiteral("mode/floating"), false).toBool();
    m_glassEnabled = m_settings.value(QStringLiteral("ui/glassEnabled"), true).toBool();
    m_privacyBlur = m_settings.value(QStringLiteral("ui/privacyBlur"), false).toBool();
    m_compactMode = m_settings.value(QStringLiteral("ui/compactMode"), false).toBool();
    m_autoCompact = m_settings.value(QStringLiteral("ui/autoCompact"), true).toBool();
    m_notificationsMuted = m_settings.value(QStringLiteral("ui/notificationsMuted"), false).toBool();
    m_glassOpacity = qBound(0.25, m_settings.value(QStringLiteral("ui/glassOpacity"), 0.72).toReal(), 0.96);
    m_zoomFactor = qBound(0.65, m_settings.value(QStringLiteral("ui/zoomFactor"), 1.0).toReal(), 1.5);

    m_width = qBound(kMinWidth, m_settings.value(QStringLiteral("geometry/width"), kDefaultWidth).toInt(), kMaxWidth);
    m_height = qBound(kMinHeight, m_settings.value(QStringLiteral("geometry/height"), kDefaultHeight).toInt(), kMaxHeight);
    m_posX = m_settings.value(QStringLiteral("geometry/x"), -1).toInt();
    m_posY = m_settings.value(QStringLiteral("geometry/y"), -1).toInt();

    QDir().mkpath(storagePath());
    QDir().mkpath(cachePath());
}

WidgetController::~WidgetController()
{
    commitGeometry();
}

bool WidgetController::isWayland() const
{
    return QGuiApplication::platformName().startsWith(QStringLiteral("wayland"));
}

QString WidgetController::storagePath() const
{
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/profile");
}

QString WidgetController::cachePath() const
{
    return QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + QStringLiteral("/webcache");
}

QString WidgetController::downloadPath() const
{
    const QString dl = QStandardPaths::writableLocation(QStandardPaths::DownloadLocation);
    return dl.isEmpty() ? QDir::homePath() : dl;
}

void WidgetController::clampGeometryToScreen()
{
    QScreen *screen = m_window && m_window->screen() ? m_window->screen() : QGuiApplication::primaryScreen();
    if (!screen) {
        if (m_posX < 0) m_posX = 40;
        if (m_posY < 0) m_posY = 52;
        return;
    }

    const QRect geo = screen->geometry();
    const int maxW = qMin(kMaxWidth, qMax(kMinWidth, geo.width() - 32));
    const int maxH = qMin(kMaxHeight, qMax(kMinHeight, geo.height() - 80));
    m_width = qBound(kMinWidth, m_width, maxW);
    m_height = qBound(kMinHeight, m_height, maxH);

    // Default placement: neat right-hand card opposite Aurora Waves on the left
    if (m_posX < 0 || m_posY < 0) {
        m_posX = qMax(16, geo.width() - m_width - 24);
        m_posY = 52;
    }

    m_posX = qBound(8, m_posX, qMax(8, geo.width() - m_width - 8));
    m_posY = qBound(34, m_posY, qMax(34, geo.height() - m_height - 16));
}

void WidgetController::attachWindow(QQuickWindow *window)
{
    m_window = window;
    if (!m_window) {
        return;
    }

    clampGeometryToScreen();

    m_window->setColor(Qt::transparent);
    m_window->setFlags(Qt::FramelessWindowHint);
    m_window->resize(m_width, m_height);

    connect(m_window, &QWindow::widthChanged, this, &WidgetController::updateBlurRegion);
    connect(m_window, &QWindow::heightChanged, this, &WidgetController::updateBlurRegion);
    connect(m_window, &QWindow::visibleChanged, this, [this](bool visible) {
        if (visible) {
            QTimer::singleShot(40, this, &WidgetController::updateBlurRegion);
        }
        updateTrayMenuState();
    });

    applyLayerShell(false);
    m_window->show();
    QTimer::singleShot(80, this, &WidgetController::updateBlurRegion);
}

void WidgetController::applyLayerShell(bool forceRemap)
{
    if (!m_window) {
        return;
    }

    clampGeometryToScreen();
    const bool useTopLayer = m_floatingMode || m_elevated;

    if (isWayland()) {
        const bool wasVisible = m_window->isVisible();
        if (forceRemap && wasVisible) {
            m_window->hide();
        }

        if (auto *layerWin = LayerShellQt::Window::get(m_window)) {
            layerWin->setScope(QStringLiteral("whatsglass-widget"));
            layerWin->setAnchors(LayerShellQt::Window::AnchorTop | LayerShellQt::Window::AnchorLeft);
            layerWin->setExclusiveZone(-1);
            layerWin->setMargins(QMargins(m_posX, m_posY, 0, 0));
            layerWin->setDesiredSize(QSize(m_width, m_height));
            layerWin->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityOnDemand);
            layerWin->setCloseOnDismissed(false);
            layerWin->setActivateOnShow(useTopLayer);
            layerWin->setLayer(useTopLayer ? LayerShellQt::Window::LayerTop : LayerShellQt::Window::LayerBottom);
        }

        m_window->resize(m_width, m_height);

        if (forceRemap && wasVisible) {
            m_window->show();
            if (useTopLayer) {
                m_window->requestActivate();
            }
        }
    } else {
        Qt::WindowFlags flags = Qt::FramelessWindowHint | Qt::Tool;
        if (useTopLayer) {
            flags |= Qt::WindowStaysOnTopHint;
        } else {
            flags |= Qt::WindowStaysOnBottomHint;
        }
        const bool wasVisible = m_window->isVisible();
        m_window->setFlags(flags);
        m_window->setGeometry(m_posX, m_posY, m_width, m_height);
        if (wasVisible) {
            m_window->show();
        }
    }

    updateBlurRegion();
    Q_EMIT geometryChanged();
    updateTrayMenuState();
}

void WidgetController::updateBlurRegion()
{
    if (!m_window) {
        return;
    }

    if (!m_glassEnabled) {
        KWindowEffects::enableBlurBehind(m_window, false);
        return;
    }

    QPainterPath path;
    path.addRoundedRect(QRectF(0, 0, m_window->width(), m_window->height()), kCornerRadius, kCornerRadius);
    const QPolygon poly = path.toFillPolygon().toPolygon();
    const QRegion roundedRegion(poly);
    KWindowEffects::enableBlurBehind(m_window, true, roundedRegion);
}

void WidgetController::setupGlobalShortcut()
{
    m_shortcutAction = new QAction(QStringLiteral("Toggle WhatsGlass Widget"), this);
    m_shortcutAction->setObjectName(QStringLiteral("toggle_whatsglass"));
    connect(m_shortcutAction, &QAction::triggered, this, &WidgetController::toggleFromShortcut);
    KGlobalAccel::setGlobalShortcut(m_shortcutAction, QKeySequence(Qt::META | Qt::Key_W));
}

void WidgetController::setupTrayIcon()
{
    if (!QSystemTrayIcon::isSystemTrayAvailable()) {
        return;
    }

    m_trayIcon = new QSystemTrayIcon(this);
    m_trayMenu = new QMenu();

    m_actToggleVisible = m_trayMenu->addAction(QStringLiteral("Show / Hide (Meta+W)"));
    connect(m_actToggleVisible, &QAction::triggered, this, &WidgetController::toggleFromShortcut);

    m_trayMenu->addSeparator();

    m_actModeDesktop = m_trayMenu->addAction(QStringLiteral("Desktop Mode (Pinned on Wallpaper)"));
    m_actModeDesktop->setCheckable(true);
    connect(m_actModeDesktop, &QAction::triggered, this, &WidgetController::pinToDesktop);

    m_actModeFloating = m_trayMenu->addAction(QStringLiteral("Floating Mode (Overlay Above Windows)"));
    m_actModeFloating->setCheckable(true);
    connect(m_actModeFloating, &QAction::triggered, this, &WidgetController::showFloating);

    m_trayMenu->addSeparator();

    m_actGlass = m_trayMenu->addAction(QStringLiteral("Frosted Glass Theme"));
    m_actGlass->setCheckable(true);
    connect(m_actGlass, &QAction::toggled, this, &WidgetController::setGlassEnabled);

    m_actPrivacy = m_trayMenu->addAction(QStringLiteral("Privacy Blur"));
    m_actPrivacy->setCheckable(true);
    connect(m_actPrivacy, &QAction::toggled, this, &WidgetController::setPrivacyBlur);

    m_actMute = m_trayMenu->addAction(QStringLiteral("Mute Notifications"));
    m_actMute->setCheckable(true);
    connect(m_actMute, &QAction::toggled, this, &WidgetController::setNotificationsMuted);

    m_trayMenu->addSeparator();

    auto *actReset = m_trayMenu->addAction(QStringLiteral("Reset Position & Size"));
    connect(actReset, &QAction::triggered, this, &WidgetController::resetGeometry);

    auto *actReload = m_trayMenu->addAction(QStringLiteral("Reload WhatsApp"));
    connect(actReload, &QAction::triggered, this, &WidgetController::requestReload);

    m_trayMenu->addSeparator();

    auto *actQuit = m_trayMenu->addAction(QStringLiteral("Quit WhatsGlass"));
    connect(actQuit, &QAction::triggered, this, &WidgetController::quitApp);

    m_trayIcon->setContextMenu(m_trayMenu);
    connect(m_trayIcon, &QSystemTrayIcon::activated, this, [this](QSystemTrayIcon::ActivationReason reason) {
        if (reason == QSystemTrayIcon::Trigger || reason == QSystemTrayIcon::MiddleClick) {
            toggleFromShortcut();
        }
    });

    updateTrayIcon();
    updateTrayMenuState();
    m_trayIcon->show();
}

void WidgetController::updateTrayMenuState()
{
    if (!m_trayMenu) {
        return;
    }

    if (m_actModeDesktop) {
        m_actModeDesktop->setChecked(!m_floatingMode && !m_elevated);
    }
    if (m_actModeFloating) {
        m_actModeFloating->setChecked(m_floatingMode || m_elevated);
    }
    if (m_actGlass) {
        m_actGlass->blockSignals(true);
        m_actGlass->setChecked(m_glassEnabled);
        m_actGlass->blockSignals(false);
    }
    if (m_actPrivacy) {
        m_actPrivacy->blockSignals(true);
        m_actPrivacy->setChecked(m_privacyBlur);
        m_actPrivacy->blockSignals(false);
    }
    if (m_actMute) {
        m_actMute->blockSignals(true);
        m_actMute->setChecked(m_notificationsMuted);
        m_actMute->blockSignals(false);
    }
}

QIcon WidgetController::renderTrayIcon(int unreadCount) const
{
    const int size = 64;
    QPixmap pix(size, size);
    pix.fill(Qt::transparent);

    QPainter p(&pix);
    p.setRenderHint(QPainter::Antialiasing, true);

    // Emerald glass circle
    QLinearGradient grad(0, 0, size, size);
    grad.setColorAt(0.0, QColor(QStringLiteral("#34e89e")));
    grad.setColorAt(1.0, QColor(QStringLiteral("#0f9b58")));

    p.setPen(QPen(QColor(255, 255, 255, 110), 2.0));
    p.setBrush(grad);
    p.drawEllipse(QRectF(4, 4, size - 8, size - 8));

    // Minimal speech bubble glyph inside
    QPainterPath bubble;
    bubble.addRoundedRect(QRectF(17, 18, 30, 24), 10, 10);
    QPolygonF tail;
    tail << QPointF(24, 41) << QPointF(18, 48) << QPointF(31, 41);
    bubble.addPolygon(tail);
    p.setPen(Qt::NoPen);
    p.setBrush(QColor(255, 255, 255, 240));
    p.drawPath(bubble);

    // Three subtle chat dots
    p.setBrush(QColor(QStringLiteral("#0f9b58")));
    p.drawEllipse(QPointF(25, 30), 2.5, 2.5);
    p.drawEllipse(QPointF(32, 30), 2.5, 2.5);
    p.drawEllipse(QPointF(39, 30), 2.5, 2.5);

    // Unread count pill badge
    if (unreadCount > 0) {
        const QString label = unreadCount > 99 ? QStringLiteral("99+") : QString::number(unreadCount);
        const qreal pillW = label.size() >= 3 ? 34.0 : (label.size() == 2 ? 28.0 : 24.0);
        const QRectF badgeRect(size - pillW - 1, 1, pillW, 24);

        p.setPen(QPen(QColor(20, 20, 24, 220), 2.0));
        p.setBrush(QColor(QStringLiteral("#ff3b5c")));
        p.drawRoundedRect(badgeRect, 12, 12);

        QFont font = p.font();
        font.setPixelSize(label.size() >= 3 ? 11 : 13);
        font.setBold(true);
        p.setFont(font);
        p.setPen(Qt::white);
        p.drawText(badgeRect, Qt::AlignCenter, label);
    }

    p.end();
    return QIcon(pix);
}

void WidgetController::updateTrayIcon()
{
    if (!m_trayIcon) {
        return;
    }
    m_trayIcon->setIcon(renderTrayIcon(m_unreadCount));
    if (m_unreadCount > 0) {
        m_trayIcon->setToolTip(QStringLiteral("WhatsGlass — %1 unread message%2")
                                   .arg(m_unreadCount)
                                   .arg(m_unreadCount == 1 ? QString() : QStringLiteral("s")));
    } else {
        m_trayIcon->setToolTip(QStringLiteral("WhatsGlass — Desktop WhatsApp Widget (Meta+W)"));
    }
}

void WidgetController::setFloatingMode(bool floating)
{
    if (m_floatingMode == floating && !m_elevated) {
        return;
    }
    m_floatingMode = floating;
    m_elevated = false;
    m_settings.setValue(QStringLiteral("mode/floating"), m_floatingMode);
    Q_EMIT floatingModeChanged();
    Q_EMIT elevatedChanged();

    if (m_window) {
        if (!m_window->isVisible()) {
            applyLayerShell(false);
            m_window->show();
            if (m_floatingMode) {
                m_window->requestActivate();
            }
        } else {
            applyLayerShell(true);
        }
    }
}

void WidgetController::pinToDesktop()
{
    setFloatingMode(false);
}

void WidgetController::showFloating()
{
    setFloatingMode(true);
}

void WidgetController::hideToTray()
{
    if (!m_window) {
        return;
    }
    if (!m_floatingMode && m_elevated) {
        // Return smoothly to desktop wallpaper layer
        m_elevated = false;
        Q_EMIT elevatedChanged();
        applyLayerShell(true);
        return;
    }
    m_window->hide();
    updateTrayMenuState();
}

void WidgetController::toggleFromShortcut()
{
    if (!m_window) {
        return;
    }

    if (!m_window->isVisible()) {
        // Hidden -> bring up on top immediately
        if (!m_floatingMode) {
            m_elevated = true;
            Q_EMIT elevatedChanged();
        }
        applyLayerShell(false);
        m_window->show();
        m_window->requestActivate();
        QTimer::singleShot(50, this, &WidgetController::updateBlurRegion);
        return;
    }

    if (m_floatingMode) {
        // Floating mode visible -> hide to tray
        m_window->hide();
        updateTrayMenuState();
    } else {
        // Desktop mode: toggle temporary elevation above all windows
        m_elevated = !m_elevated;
        Q_EMIT elevatedChanged();
        applyLayerShell(true);
    }
}

void WidgetController::moveBy(int dx, int dy)
{
    if (!m_window || (dx == 0 && dy == 0)) {
        return;
    }
    m_posX += dx;
    m_posY += dy;
    clampGeometryToScreen();

    if (isWayland()) {
        if (auto *layerWin = LayerShellQt::Window::get(m_window)) {
            layerWin->setMargins(QMargins(m_posX, m_posY, 0, 0));
        }
        m_window->requestUpdate();
    } else {
        m_window->setPosition(m_posX, m_posY);
    }
}

void WidgetController::resizeBy(int dw, int dh, bool anchorLeft, bool anchorTop)
{
    if (!m_window || (dw == 0 && dh == 0)) {
        return;
    }

    const int oldW = m_width;
    const int oldH = m_height;
    m_width = qBound(kMinWidth, m_width + dw, kMaxWidth);
    m_height = qBound(kMinHeight, m_height + dh, kMaxHeight);

    if (!anchorLeft) {
        m_posX -= (m_width - oldW);
    }
    if (!anchorTop) {
        m_posY -= (m_height - oldH);
    }

    clampGeometryToScreen();

    if (isWayland()) {
        if (auto *layerWin = LayerShellQt::Window::get(m_window)) {
            layerWin->setMargins(QMargins(m_posX, m_posY, 0, 0));
            layerWin->setDesiredSize(QSize(m_width, m_height));
        }
        m_window->resize(m_width, m_height);
    } else {
        m_window->setGeometry(m_posX, m_posY, m_width, m_height);
    }

    updateBlurRegion();
    Q_EMIT geometryChanged();
}

void WidgetController::setPresetSize(int width, int height)
{
    const int oldW = m_width;
    m_width = qBound(kMinWidth, width, kMaxWidth);
    m_height = qBound(kMinHeight, height, kMaxHeight);

    // Keep right edge roughly anchored when expanding/shrinking if widget is on right half of screen
    QScreen *screen = m_window && m_window->screen() ? m_window->screen() : QGuiApplication::primaryScreen();
    if (screen && (m_posX + oldW / 2) > (screen->geometry().width() / 2)) {
        m_posX -= (m_width - oldW);
    }

    clampGeometryToScreen();
    if (m_window) {
        if (isWayland()) {
            if (auto *layerWin = LayerShellQt::Window::get(m_window)) {
                layerWin->setMargins(QMargins(m_posX, m_posY, 0, 0));
                layerWin->setDesiredSize(QSize(m_width, m_height));
            }
            m_window->resize(m_width, m_height);
        } else {
            m_window->setGeometry(m_posX, m_posY, m_width, m_height);
        }
        updateBlurRegion();
    }
    commitGeometry();
    Q_EMIT geometryChanged();
}

void WidgetController::commitGeometry()
{
    m_settings.setValue(QStringLiteral("geometry/x"), m_posX);
    m_settings.setValue(QStringLiteral("geometry/y"), m_posY);
    m_settings.setValue(QStringLiteral("geometry/width"), m_width);
    m_settings.setValue(QStringLiteral("geometry/height"), m_height);
    m_settings.sync();
}

void WidgetController::resetGeometry()
{
    m_width = kDefaultWidth;
    m_height = kDefaultHeight;
    m_posX = -1;
    m_posY = -1;
    clampGeometryToScreen();
    applyLayerShell(false);
    commitGeometry();
    Q_EMIT toastRequested(QStringLiteral("Position & size reset"));
}

void WidgetController::setGlassEnabled(bool enabled)
{
    if (m_glassEnabled == enabled) {
        return;
    }
    m_glassEnabled = enabled;
    m_settings.setValue(QStringLiteral("ui/glassEnabled"), m_glassEnabled);
    updateBlurRegion();
    updateTrayMenuState();
    Q_EMIT glassEnabledChanged();
}

void WidgetController::setPrivacyBlur(bool blurred)
{
    if (m_privacyBlur == blurred) {
        return;
    }
    m_privacyBlur = blurred;
    m_settings.setValue(QStringLiteral("ui/privacyBlur"), m_privacyBlur);
    updateTrayMenuState();
    Q_EMIT privacyBlurChanged();
}

void WidgetController::setCompactMode(bool compact)
{
    if (m_compactMode == compact) {
        return;
    }
    m_compactMode = compact;
    m_settings.setValue(QStringLiteral("ui/compactMode"), m_compactMode);
    Q_EMIT compactModeChanged();
}

void WidgetController::setAutoCompact(bool autoCompact)
{
    if (m_autoCompact == autoCompact) {
        return;
    }
    m_autoCompact = autoCompact;
    m_settings.setValue(QStringLiteral("ui/autoCompact"), m_autoCompact);
    Q_EMIT autoCompactChanged();
}

void WidgetController::setNotificationsMuted(bool muted)
{
    if (m_notificationsMuted == muted) {
        return;
    }
    m_notificationsMuted = muted;
    m_settings.setValue(QStringLiteral("ui/notificationsMuted"), m_notificationsMuted);
    updateTrayMenuState();
    Q_EMIT notificationsMutedChanged();
}

void WidgetController::setGlassOpacity(qreal opacity)
{
    const qreal clamped = qBound(0.25, opacity, 0.96);
    if (qFuzzyCompare(m_glassOpacity, clamped)) {
        return;
    }
    m_glassOpacity = clamped;
    m_settings.setValue(QStringLiteral("ui/glassOpacity"), m_glassOpacity);
    Q_EMIT glassOpacityChanged();
}

void WidgetController::setZoomFactor(qreal zoom)
{
    const qreal clamped = qBound(0.65, zoom, 1.5);
    if (qFuzzyCompare(m_zoomFactor, clamped)) {
        return;
    }
    m_zoomFactor = clamped;
    m_settings.setValue(QStringLiteral("ui/zoomFactor"), m_zoomFactor);
    Q_EMIT zoomFactorChanged();
}

void WidgetController::setUnreadCount(int count)
{
    const int safeCount = qMax(0, count);
    if (m_unreadCount == safeCount) {
        return;
    }
    m_unreadCount = safeCount;
    updateTrayIcon();
    Q_EMIT unreadCountChanged();
}

QString WidgetController::autostartFilePath() const
{
    return QStandardPaths::writableLocation(QStandardPaths::ConfigLocation)
        + QStringLiteral("/autostart/whatsglass.desktop");
}

bool WidgetController::autostartEnabled() const
{
    return QFile::exists(autostartFilePath());
}

void WidgetController::setAutostartEnabled(bool enabled)
{
    const QString path = autostartFilePath();
    if (enabled) {
        QDir().mkpath(QFileInfo(path).absolutePath());
        QFile file(path);
        if (file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
            QTextStream out(&file);
            out << "[Desktop Entry]\n"
                << "Type=Application\n"
                << "Name=WhatsGlass\n"
                << "Comment=Frosted-glass WhatsApp Desktop Widget for KDE Plasma\n"
                << "Exec=" << QCoreApplication::applicationFilePath() << "\n"
                << "Icon=whatsglass\n"
                << "Terminal=false\n"
                << "Categories=Network;InstantMessaging;\n"
                << "X-KDE-autostart-after=panel\n";
        }
    } else {
        QFile::remove(path);
    }
    Q_EMIT autostartEnabledChanged();
}

void WidgetController::openExternalUrl(const QUrl &url)
{
    if (url.isValid() && (url.scheme() == QStringLiteral("http") || url.scheme() == QStringLiteral("https") || url.scheme() == QStringLiteral("mailto"))) {
        QDesktopServices::openUrl(url);
    }
}

void WidgetController::openDownloadsFolder()
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(downloadPath()));
}

void WidgetController::showNotification(const QString &title, const QString &body)
{
    if (m_notificationsMuted) {
        return;
    }

    auto *notif = new KNotification(QStringLiteral("notification"), KNotification::CloseOnTimeout, this);
    notif->setComponentName(QStringLiteral("plasma_workspace"));
    notif->setTitle(title.isEmpty() ? QStringLiteral("WhatsGlass") : title);
    notif->setText(m_privacyBlur ? QStringLiteral("New message received") : body);
    notif->setIconName(QStringLiteral("internet-chat"));
    auto *action = notif->addDefaultAction(QStringLiteral("Open Chat"));
    connect(action, &KNotificationAction::activated, this, [this]() {
        if (!m_window) {
            return;
        }
        if (!m_floatingMode) {
            m_elevated = true;
            Q_EMIT elevatedChanged();
            applyLayerShell(true);
        } else {
            m_window->show();
            m_window->requestActivate();
        }
        Q_EMIT notificationActivated();
    });
    notif->sendEvent();
}

void WidgetController::requestReload()
{
    Q_EMIT reloadRequested();
}

void WidgetController::quitApp()
{
    commitGeometry();
    QCoreApplication::quit();
}

QString WidgetController::injectScriptSource() const
{
    QFile f(QStringLiteral(":/qml/whatsapp_inject.js"));
    if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return QString::fromUtf8(f.readAll());
    }
    return QString();
}
