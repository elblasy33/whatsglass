#pragma once

#include <QAction>
#include <QMenu>
#include <QObject>
#include <QQuickWindow>
#include <QSettings>
#include <QSystemTrayIcon>
#include <QUrl>

class WidgetController : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "io.github.whatsglass.Control")

    Q_PROPERTY(bool floatingMode READ floatingMode WRITE setFloatingMode NOTIFY floatingModeChanged)
    Q_PROPERTY(bool elevated READ elevated NOTIFY elevatedChanged)
    Q_PROPERTY(bool glassEnabled READ glassEnabled WRITE setGlassEnabled NOTIFY glassEnabledChanged)
    Q_PROPERTY(bool privacyBlur READ privacyBlur WRITE setPrivacyBlur NOTIFY privacyBlurChanged)
    Q_PROPERTY(bool compactMode READ compactMode WRITE setCompactMode NOTIFY compactModeChanged)
    Q_PROPERTY(bool autoCompact READ autoCompact WRITE setAutoCompact NOTIFY autoCompactChanged)
    Q_PROPERTY(bool notificationsMuted READ notificationsMuted WRITE setNotificationsMuted NOTIFY notificationsMutedChanged)
    Q_PROPERTY(bool autostartEnabled READ autostartEnabled WRITE setAutostartEnabled NOTIFY autostartEnabledChanged)
    Q_PROPERTY(qreal glassOpacity READ glassOpacity WRITE setGlassOpacity NOTIFY glassOpacityChanged)
    Q_PROPERTY(qreal zoomFactor READ zoomFactor WRITE setZoomFactor NOTIFY zoomFactorChanged)
    Q_PROPERTY(int unreadCount READ unreadCount WRITE setUnreadCount NOTIFY unreadCountChanged)
    Q_PROPERTY(int widgetWidth READ widgetWidth NOTIFY geometryChanged)
    Q_PROPERTY(int widgetHeight READ widgetHeight NOTIFY geometryChanged)
    Q_PROPERTY(QString storagePath READ storagePath CONSTANT)
    Q_PROPERTY(QString cachePath READ cachePath CONSTANT)
    Q_PROPERTY(QString downloadPath READ downloadPath CONSTANT)

public:
    explicit WidgetController(QObject *parent = nullptr);
    ~WidgetController() override;

    void attachWindow(QQuickWindow *window);
    void setupGlobalShortcut();
    void setupTrayIcon();

    bool floatingMode() const { return m_floatingMode; }
    void setFloatingMode(bool floating);

    bool elevated() const { return m_elevated; }

    bool glassEnabled() const { return m_glassEnabled; }
    void setGlassEnabled(bool enabled);

    bool privacyBlur() const { return m_privacyBlur; }
    void setPrivacyBlur(bool blurred);

    bool compactMode() const { return m_compactMode; }
    void setCompactMode(bool compact);

    bool autoCompact() const { return m_autoCompact; }
    void setAutoCompact(bool autoCompact);

    bool notificationsMuted() const { return m_notificationsMuted; }
    void setNotificationsMuted(bool muted);

    bool autostartEnabled() const;
    void setAutostartEnabled(bool enabled);

    qreal glassOpacity() const { return m_glassOpacity; }
    void setGlassOpacity(qreal opacity);

    qreal zoomFactor() const { return m_zoomFactor; }
    void setZoomFactor(qreal zoom);

    int unreadCount() const { return m_unreadCount; }
    void setUnreadCount(int count);

    int widgetWidth() const { return m_width; }
    int widgetHeight() const { return m_height; }

    QString storagePath() const;
    QString cachePath() const;
    QString downloadPath() const;

public Q_SLOTS:
    // D-Bus & QML invokable actions
    Q_INVOKABLE void toggleFromShortcut();
    Q_INVOKABLE void showFloating();
    Q_INVOKABLE void pinToDesktop();
    Q_INVOKABLE void hideToTray();
    Q_INVOKABLE void moveBy(int dx, int dy);
    Q_INVOKABLE void resizeBy(int dw, int dh, bool anchorLeft = true, bool anchorTop = true);
    Q_INVOKABLE void commitGeometry();
    Q_INVOKABLE void resetGeometry();
    Q_INVOKABLE void setPresetSize(int width, int height);
    Q_INVOKABLE void openExternalUrl(const QUrl &url);
    Q_INVOKABLE void openDownloadsFolder();
    Q_INVOKABLE void showNotification(const QString &title, const QString &body);
    Q_INVOKABLE void updateBlurRegion();
    Q_INVOKABLE void requestReload();
    Q_INVOKABLE void quitApp();
    Q_INVOKABLE QString injectScriptSource() const;

Q_SIGNALS:
    void floatingModeChanged();
    void elevatedChanged();
    void glassEnabledChanged();
    void privacyBlurChanged();
    void compactModeChanged();
    void autoCompactChanged();
    void notificationsMutedChanged();
    void autostartEnabledChanged();
    void glassOpacityChanged();
    void zoomFactorChanged();
    void unreadCountChanged();
    void geometryChanged();
    void reloadRequested();
    void notificationActivated();
    void toastRequested(const QString &message);

private:
    void applyLayerShell(bool forceRemap = false);
    void clampGeometryToScreen();
    void updateTrayIcon();
    void updateTrayMenuState();
    QIcon renderTrayIcon(int unreadCount) const;
    QString autostartFilePath() const;
    bool isWayland() const;

    QQuickWindow *m_window = nullptr;
    QSettings m_settings;
    QSystemTrayIcon *m_trayIcon = nullptr;
    QMenu *m_trayMenu = nullptr;
    QAction *m_actToggleVisible = nullptr;
    QAction *m_actModeDesktop = nullptr;
    QAction *m_actModeFloating = nullptr;
    QAction *m_actGlass = nullptr;
    QAction *m_actPrivacy = nullptr;
    QAction *m_actMute = nullptr;
    QAction *m_shortcutAction = nullptr;

    bool m_floatingMode = false;     // false = Pinned on Desktop (LayerBottom), true = Floating Overlay (LayerTop)
    bool m_elevated = false;         // true when temporarily popped above windows from Desktop mode via Meta+W
    bool m_glassEnabled = true;
    bool m_privacyBlur = false;
    bool m_compactMode = false;
    bool m_autoCompact = true;
    bool m_notificationsMuted = false;
    qreal m_glassOpacity = 0.72;
    qreal m_zoomFactor = 1.0;
    int m_unreadCount = 0;

    int m_posX = -1;
    int m_posY = -1;
    int m_width = 410;
    int m_height = 720;
};
