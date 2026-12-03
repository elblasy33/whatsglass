#pragma once

#include <QMargins>
#include <QObject>
#include <QSize>
#include <QString>
#include <QWindow>

namespace QtWebEngineQuick {
void initialize();
}

namespace LayerShellQt {

class Window : public QObject
{
public:
    enum Anchor {
        AnchorNone = 0,
        AnchorTop = 1,
        AnchorBottom = 2,
        AnchorLeft = 4,
        AnchorRight = 8,
    };
    Q_DECLARE_FLAGS(Anchors, Anchor)

    enum Layer {
        LayerBackground = 0,
        LayerBottom = 1,
        LayerTop = 2,
        LayerOverlay = 3,
    };

    enum KeyboardInteractivity {
        KeyboardInteractivityNone = 0,
        KeyboardInteractivityExclusive = 1,
        KeyboardInteractivityOnDemand = 2,
    };

    enum ScreenConfiguration {
        ScreenFromQWindow = 0,
        ScreenFromCompositor = 1,
    };

    void setAnchors(Anchors anchor);
    Anchors anchors() const;

    void setExclusiveZone(int32_t zone);
    int32_t exclusionZone() const;

    void setExclusiveEdge(Anchor edge);
    Anchor exclusiveEdge() const;

    void setMargins(const QMargins &margins);
    QMargins margins() const;

    void setKeyboardInteractivity(KeyboardInteractivity interactivity);
    KeyboardInteractivity keyboardInteractivity() const;

    void setLayer(Layer layer);
    Layer layer() const;

    void setScope(const QString &scope);
    QString scope() const;

    void setDesiredSize(const QSize &size);
    QSize desiredSize() const;

    void setActivateOnShow(bool activate);
    bool activateOnShow() const;

    void setCloseOnDismissed(bool close);
    bool closeOnDismissed() const;

    void setScreenConfiguration(ScreenConfiguration screenConfiguration);
    ScreenConfiguration screenConfiguration() const;

    static Window *get(QWindow *window);
};

Q_DECLARE_OPERATORS_FOR_FLAGS(Window::Anchors)

namespace Shell {
void useLayerShell();
}

} // namespace LayerShellQt
