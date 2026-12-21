import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Controls.Material
import QtQuick.Layouts
import MatrixSettings

// Окно настроек «матричного дождя». Предпросмотр — тот же MatrixRain,
// что и на локскрине; его свойства связаны со свойствами бэкенда
// напрямую, поэтому предпросмотр меняется от слайдеров сразу,
// а в файлы значения пишутся только по «Сохранить» или включению.
Window {
    id: root
    width: 720
    height: 600
    minimumWidth: 560
    minimumHeight: 480
    title: qsTr("Matrix Settings")
    visible: true
    Material.theme: settingsBackend.effectiveDark ? Material.Dark : Material.Light
    Material.accent: "#3dade9"
    color: settingsBackend.effectiveDark ? "#101010" : "#f0f0f0"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // ---- Живой предпросмотр ----
        QQC2.Frame {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 200
            background: Rectangle { color: "black" }

            MatrixRain {
                anchors.fill: parent
                amount: settingsBackend.amount
                density: settingsBackend.density
                speed: settingsBackend.speed
                hue: settingsBackend.hue
                random: settingsBackend.random
                smooth: settingsBackend.smooth
                fontFamily: settingsBackend.fontFamily
                fontSize: settingsBackend.fontSize
                cyrillic: settingsBackend.cyrillic
            }
        }

        // ---- Настройки ----
        GridLayout {
            Layout.fillWidth: true
            columns: 3

            QQC2.Label { text: qsTr("Глифы (1-%1):").arg(settingsBackend.maxGlyphAmount) }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 1; to: settingsBackend.maxGlyphAmount; stepSize: 1
                value: settingsBackend.amount
                onValueChanged: settingsBackend.amount = value
            }
            QQC2.Label { text: settingsBackend.amount; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Плотность (5-50):") }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 5; to: 50; stepSize: 1
                value: settingsBackend.density
                onValueChanged: settingsBackend.density = value
            }
            QQC2.Label { text: settingsBackend.density; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Скорость (1-10):") }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 1; to: 10; stepSize: 1
                value: settingsBackend.speed
                onValueChanged: settingsBackend.speed = value
            }
            QQC2.Label { text: settingsBackend.speed; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Тон (1-255):") }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 1; to: 255; stepSize: 1
                value: settingsBackend.hue
                enabled: !settingsBackend.random
                onValueChanged: settingsBackend.hue = value
            }
            QQC2.Label { text: settingsBackend.random ? "" : settingsBackend.hue; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Шрифт:") }
            QQC2.ComboBox {
                id: fontCombo
                Layout.fillWidth: true
                model: settingsBackend.monospaceFontFamilies()
                // Без привязки currentIndex: привязка приводила к
                // самопроизвольным сменам выбора. Начальный индекс —
                // в Component.onCompleted, внешние смены — в Connections.
                onActivated: (index) => { settingsBackend.fontFamily = model[index] }
                Component.onCompleted: {
                    const idx = model.indexOf(settingsBackend.fontFamily)
                    if (idx >= 0) currentIndex = idx
                }
            }
            QQC2.Label { text: ""; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Размер шрифта (8-32):") }
            QQC2.Slider {
                Layout.fillWidth: true
                from: 8; to: 32; stepSize: 1
                value: settingsBackend.fontSize
                onValueChanged: settingsBackend.fontSize = value
            }
            QQC2.Label { text: settingsBackend.fontSize; Layout.preferredWidth: 30 }

            QQC2.Label { text: qsTr("Тема:") }
            QQC2.ComboBox {
                id: themeCombo
                Layout.fillWidth: true
                // Как у комбобокса шрифта: без привязки currentIndex.
                model: [qsTr("Как в системе"), qsTr("Светлая"), qsTr("Тёмная")]
                onActivated: (index) => {
                    const themes = ["system", "light", "dark"]
                    settingsBackend.theme = themes[index]
                }
                Component.onCompleted: {
                    const themes = ["system", "light", "dark"]
                    currentIndex = Math.max(0, themes.indexOf(settingsBackend.theme))
                }
            }
            QQC2.Label { text: ""; Layout.preferredWidth: 30 }
        }

        QQC2.CheckBox {
            text: qsTr("Случайные цвета")
            checked: settingsBackend.random
            onToggled: settingsBackend.random = checked
        }

        QQC2.CheckBox {
            text: qsTr("Плавная смена тона")
            checked: settingsBackend.smooth
            enabled: settingsBackend.random
            onToggled: settingsBackend.smooth = checked
        }

        QQC2.CheckBox {
            text: qsTr("Кириллица")
            checked: settingsBackend.cyrillic
            onToggled: settingsBackend.cyrillic = checked
        }

        QQC2.CheckBox {
            text: qsTr("Включить заставку")
            checked: settingsBackend.isInstalled
            enabled: !settingsBackend.busy
            onToggled: settingsBackend.setEnabled(checked)
        }

        // ---- Кнопки и статус ----
        RowLayout {
            Layout.fillWidth: true

            QQC2.Label {
                id: statusLabel
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: settingsBackend.effectiveDark ? "#888888" : "#666666"
            }

            QQC2.Button {
                text: qsTr("Сбросить")
                onClicked: settingsBackend.resetToDefaults()
            }
            QQC2.Button {
                text: qsTr("Сохранить")
                onClicked: settingsBackend.saveSettings()
            }
        }
    }

    Connections {
        target: settingsBackend
        function onStatusMessage(message) { statusLabel.text = message }
        // Внешняя смена шрифта («Сбросить») — вернуть список к значению.
        function onFontFamilyChanged() {
            const idx = fontCombo.model.indexOf(settingsBackend.fontFamily)
            if (idx >= 0 && fontCombo.currentIndex !== idx)
                fontCombo.currentIndex = idx
        }
        // Внешняя смена темы («Сбросить») — вернуть комбобокс к значению.
        function onThemeChanged() {
            const themes = ["system", "light", "dark"]
            const idx = themes.indexOf(settingsBackend.theme)
            if (idx >= 0 && themeCombo.currentIndex !== idx)
                themeCombo.currentIndex = idx
        }
    }
}
