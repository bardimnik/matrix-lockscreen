import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Window

/*
    matrix-plasma-lockscreen — окно настроек.

    Запускается обёрткой scripts/matrix-plasma-settings, которая выставляет
    QML_XHR_ALLOW_FILE_WRITE=1. Окно читает/пишет MatrixConfig.qml (тот же
    каталог) через XMLHttpRequest file:// — это и есть «конфиг» проекта:
    QML-синглтон с literal-значениями, который гритер подхватывает при
    следующей блокировке экрана (QML_DISABLE_DISK_CACHE=1 в greeter'е).

    Диапазоны — как в оригинальном src/main.h (апстрим henrypp/matrix).
*/

Window {
    id: root
    width: 460
    height: layout.implicitHeight + 2 * 24
    title: qsTr("Matrix Screensaver — Settings")
    visible: true
    color: "#101010"

    readonly property url configUrl: Qt.resolvedUrl("MatrixConfig.qml")

    // Текущие значения (инициализруются из файла, если он читается)
    property int amount: 26
    property int density: 30
    property int speed: 6
    property int hue: 85
    property bool random: false
    property bool smooth: true
    property bool escOnly: false

    Component.onCompleted: loadConfig()

    function loadConfig() {
        const xhr = new XMLHttpRequest
        xhr.open("GET", root.configUrl)
        xhr.onreadystatechange = function () {
            console.log("ZZMSC: readyState=", xhr.readyState, "status=", xhr.status)
        }
        xhr.onload = function () {
            if (xhr.status !== 200 && xhr.status !== 0) {
                console.log("ZZSET: load failed, status=", xhr.status)
                statusLabel.text = qsTr("Не удалось прочитать конфиг, используются значения по умолчанию.")
                return
            }
            try {
                parseConfig(xhr.responseText)
            } catch (e) {
                console.log("ZZMSC: parseConfig threw:", e)
            }
            console.log("ZZSET: config loaded, amount=", root.amount)
            statusLabel.text = qsTr("Конфигурация загружена.")
        }
        xhr.onerror = function () {
            console.log("ZZMSC: xhr onerror")
            statusLabel.text = qsTr("Ошибка чтения конфига (нужен QML_XHR_ALLOW_FILE_READ=1).")
        }
        xhr.send()
    }

    // Примитивный парсер «property int X: N» / «property bool X: true|false»
    function parseConfig(text) {
        const reInt = /property\s+int\s+(\w+):\s*(\d+)/g
        const reBool = /property\s+bool\s+(\w+):\s*(true|false)/g
        let m
        while ((m = reInt.exec(text)) !== null) {
            if (m[1] in root)
                root[m[1]] = parseInt(m[2], 10)
        }
        while ((m = reBool.exec(text)) !== null) {
            if (m[1] in root)
                root[m[1]] = (m[2] === "true")
        }
    }

    function saveConfig() {
        const text = [
            "pragma Singleton",
            "import QtQuick",
            "",
            "/*",
            "    MatrixConfig — хранилище настроек «матричного дождя».",
            "    Сгенерировано окном настроек matrix-plasma-lockscreen.",
            "    Значения вступят в силу при следующей блокировке экрана.",
            "*/",
            "QtObject {",
            "    property int amount: " + root.amount + "       // число глифов в палитре (1-26)",
            "    property int density: " + root.density + "      // плотность дождя (5-50)",
            "    property int speed: " + root.speed + "         // скорость падения (1-10)",
            "    property int hue: " + root.hue + "          // тон «дождя» (1-255)",
            "    property bool random: " + root.random + "   // случайные цвета",
            "    property bool smooth: " + root.smooth + "    // плавная смена тона",
            "    property bool escOnly: " + root.escOnly + "  // закрывать только по Esc",
            "}"
        ].join("\n") + "\n"

        const xhr = new XMLHttpRequest
        xhr.open("PUT", root.configUrl)
        xhr.onload = function () {
            if (xhr.status === 200 || xhr.status === 201 || xhr.status === 204) {
                console.log("ZZSET: config saved")
                statusLabel.text = qsTr("Сохранено. Значения вступят в силу при следующей блокировке экрана.")
            } else {
                console.log("ZZSET: save failed, status=", xhr.status)
                statusLabel.text = qsTr("Ошибка записи (нужен QML_XHR_ALLOW_FILE_WRITE=1).")
            }
        }
        xhr.onerror = function () {
            statusLabel.text = qsTr("Ошибка записи конфига.")
        }
        xhr.send(text)
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: 24
        spacing: 12

        QQC2.Label {
            text: qsTr("Matrix Screensaver")
            font.pixelSize: 20
            font.bold: true
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3

            QQC2.Label { text: qsTr("Глифы (1-26):") }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 1; to: 26; stepSize: 1
                value: root.amount
                onMoved: root.amount = value
            }
            QQC2.Label { text: root.amount; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Плотность (5-50):") }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 5; to: 50; stepSize: 1
                value: root.density
                onMoved: root.density = value
            }
            QQC2.Label { text: root.density; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Скорость (1-10):") }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 1; to: 10; stepSize: 1
                value: root.speed
                onMoved: root.speed = value
            }
            QQC2.Label { text: root.speed; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Тон (1-255):") }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 1; to: 255; stepSize: 1
                value: root.hue
                enabled: !root.random
                onMoved: root.hue = value
            }
            QQC2.Label { text: root.hue; Layout.preferredWidth: 30 }
        }

        QQC2.CheckBox { text: qsTr("Случайные цвета"); checked: root.random; onToggled: root.random = checked }
        QQC2.CheckBox { text: qsTr("Плавная смена тона"); checked: root.smooth; onToggled: root.smooth = checked; enabled: root.random }

        RowLayout {
            Layout.fillWidth: true

            QQC2.Label {
                id: statusLabel
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: "#888888"
            }

            QQC2.Button {
                text: qsTr("Сохранить")
                onClicked: root.saveConfig()
            }
        }
    }
}