#pragma once
#include <QObject>
#include <QStringList>

class QWindow;

// The parts of the Kiln look QML cannot do alone: KWin blur behind the window
// and asking the icon theme which of several icon names exists.
class Look : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool glass READ glass CONSTANT)
public:
    explicit Look(bool glass, QObject *parent = nullptr) : QObject(parent), m_glass(glass) {}

    // True when the compositor can blur behind this app's windows (KWin, built
    // with KF6 WindowSystem). Call after QGuiApplication exists.
    static bool blurAvailable();

    bool glass() const { return m_glass; }
    // Blur behind a window; does nothing without glass.
    void attach(QWindow *window) const;

    // First of names the icon theme has, or "" (QML then draws a letter tile).
    Q_INVOKABLE QString icon(const QStringList &names) const;

private:
    bool m_glass;
};
