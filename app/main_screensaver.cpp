#include "MatrixSettingsBackend.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("matrix-screensaver"));
    app.setOrganizationName(QStringLiteral("matrix-lockscreen"));

    MatrixSettingsBackend backend(nullptr, /* readOnly = */ true);
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("settingsBackend"), &backend);
    engine.loadFromModule(QStringLiteral("MatrixSettings"), QStringLiteral("Screensaver"));

    if (engine.rootObjects().isEmpty()) {
        qWarning() << "engine.rootObjects() is empty";
        return -1;
    }
    return app.exec();
}
