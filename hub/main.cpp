#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include "look.h"
#include "runner.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("Kiln Hub"));
    app.setDesktopFileName(QStringLiteral("kiln-hub"));
    app.setWindowIcon(QIcon::fromTheme(QStringLiteral("kiln")));

    // --tab apps|modules|kernels|updates opens that page (the welcome app uses it);
    // "software" is the old name of the apps page.
    const QStringList tabs{QStringLiteral("apps"), QStringLiteral("modules"), QStringLiteral("kernels"), QStringLiteral("updates")};
    const int i = app.arguments().indexOf(QStringLiteral("--tab"));
    QString name = i >= 0 && i + 1 < app.arguments().size() ? app.arguments().at(i + 1) : QString();
    if (name == QStringLiteral("software"))
        name = QStringLiteral("apps");
    const int tab = qMax(0, int(tabs.indexOf(name)));

    // Glass only where KWin can blur behind the window; otherwise it is solid.
    Look look(Look::blurAvailable());
    if (look.glass())
        QQuickWindow::setDefaultAlphaBuffer(true);

    Runner runner;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("runner"), &runner);
    engine.rootContext()->setContextProperty(QStringLiteral("look"), &look);
    engine.rootContext()->setContextProperty(QStringLiteral("initialTab"), tab);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated, &app, [&look](QObject *o) { look.attach(qobject_cast<QWindow *>(o)); });
    engine.loadFromModule("KilnHub", "Main");
    return app.exec();
}
