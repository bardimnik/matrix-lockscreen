import QtQuick
import MatrixSettings

// Полноэкранная заставка «матричного дождя» для окружений без
// QML-оверрайда локскрина (GNOME, XFCE и др.). Тот же MatrixRain и
// те же настройки, что и в окне matrix-settings; значения
// берутся только из QSettings через settingsBackend (только чтение).
// Пароль не спрашивается: это заставка по простою, а не локскрин.
// Выход — по клавише, клику или движению мыши (первое событие
// движения только запоминает позицию, чтобы окно не закрылось
// сразу при появлении).
Window {
    id: root
    visible: true
    visibility: Window.FullScreen
    flags: Qt.Window | Qt.WindowStaysOnTopHint
    color: "black"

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

    MouseArea {
        id: exitArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        property point lastPos: Qt.point(-1, -1)
        onClicked: Qt.quit()
        onPositionChanged: (mouse) => {
            if (lastPos.x >= 0 && (mouse.x !== lastPos.x || mouse.y !== lastPos.y))
                Qt.quit()
            lastPos = Qt.point(mouse.x, mouse.y)
        }
    }

    // Keys и forceActiveFocus применимы только к Item, а не к Window:
    // отдельный фокусируемый элемент перехватывает клавиши.
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: Qt.quit()
        Component.onCompleted: forceActiveFocus()
    }
}
