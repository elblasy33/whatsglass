#include "layershell_bridge.h"
#include "widgetcontroller.h"

#include <QApplication>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDebug>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSurfaceFormat>

int main(int argc, char *argv[])
{
    // Fix Chromium ANGLE / GBM / DMA-BUF texture corruption & refresh freezes on Intel+NVIDIA Wayland
    if (qEnvironmentVariableIsEmpty("QTWEBENGINE_CHROMIUM_FLAGS")) {
        qputenv("QTWEBENGINE_CHROMIUM_FLAGS", "--disable-gpu --disable-gpu-compositing");
    }

    // Enable Wayland Layer-Shell integration BEFORE constructing QApplication
    if (!qEnvironmentVariableIsEmpty("WAYLAND_DISPLAY")) {
        LayerShellQt::Shell::useLayerShell();
    }

    // Required before QGuiApplication for QtWebEngineQuick
    QCoreApplication::setAttribute(Qt::AA_ShareOpenGLContexts);
    QtWebEngineQuick::initialize();

    QApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("whatsglass"));
    app.setApplicationDisplayName(QStringLiteral("WhatsGlass"));
    app.setOrganizationName(QStringLiteral("whatsglass"));
    app.setDesktopFileName(QStringLiteral("whatsglass"));
    app.setQuitOnLastWindowClosed(false);

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    // Single-instance guard via Session D-Bus: second launch toggles existing widget
    QDBusConnection bus = QDBusConnection::sessionBus();
    const QString serviceName = QStringLiteral("io.github.whatsglass");
    if (!bus.registerService(serviceName)) {
        QDBusInterface iface(serviceName,
                             QStringLiteral("/Control"),
                             QStringLiteral("io.github.whatsglass.Control"),
                             bus);
        if (iface.isValid()) {
            iface.call(QStringLiteral("toggleFromShortcut"));
        }
        return 0;
    }

    WidgetController controller;
    bus.registerObject(QStringLiteral("/Control"),
                       &controller,
                       QDBusConnection::ExportAllSlots);

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("controller"), &controller);

    const QUrl url(QStringLiteral("qrc:/qml/Main.qml"));
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(1); },
        Qt::QueuedConnection);

    engine.load(url);

    if (engine.rootObjects().isEmpty()) {
        qCritical() << "WhatsGlass: Failed to load Main.qml";
        return 1;
    }

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
    if (!window) {
        qCritical() << "WhatsGlass: Root object is not a QQuickWindow";
        return 1;
    }

    controller.setupTrayIcon();
    controller.setupGlobalShortcut();
    controller.attachWindow(window);

    return app.exec();
}
