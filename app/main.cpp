#include "MatrixSettingsBackend.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("matrix-plasma-settings"));
    app.setOrganizationName(QStringLiteral("matrix-plasma-lockscreen"));

    MatrixSettingsBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("settingsBackend"), &backend);
    engine.loadFromModule(QStringLiteral("MatrixPlasmaSettings"), QStringLiteral("Main"));

    if (engine.rootObjects().isEmpty()) {
        qWarning() << "engine.rootObjects() is empty";
        return -1;
    }
    return app.exec();
}
