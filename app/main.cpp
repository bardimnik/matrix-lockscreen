#include "MatrixSettingsBackend.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("matrix-settings"));
    app.setOrganizationName(QStringLiteral("matrix-lockscreen"));
    // Стиль контролов: Material. Тема окна переключается свойством
    // Material.theme в Main.qml; Fusion палитру приложения игнорирует,
    // поэтому он не годится для светлой темы.
    QQuickStyle::setStyle(QStringLiteral("Material"));

    MatrixSettingsBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("settingsBackend"), &backend);
    engine.loadFromModule(QStringLiteral("MatrixSettings"), QStringLiteral("Main"));

    if (engine.rootObjects().isEmpty()) {
        qWarning() << "engine.rootObjects() is empty";
        return -1;
    }
    return app.exec();
}
