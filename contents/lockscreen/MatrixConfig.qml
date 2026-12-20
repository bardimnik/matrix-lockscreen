pragma Singleton
import QtQuick

/*
    MatrixConfig — хранилище настроек «матричного дождя».

    Это QML-синглтон с literal-значениями. Приложение
    matrix-settings при сохранении ПЕРЕЗАПИСЫВАЕТ этот файл
    (QFile, без XHR) в каталоге установленного оверрайда.

    Гритер (kscreenlocker_greet) запускает QML-движок с QML_DISABLE_DISK_CACHE=1,
    поэтому новые значения подхватываются при следующей блокировке экрана
    без сброса кэша.

    Значения по умолчанию — как в оригинальном src/main.h (апстрим henrypp/matrix).
*/
QtObject {
    property int amount: 26       // число глифов в палитре (1-26)
    property int density: 30      // плотность дождя (5-50)
    property int speed: 6         // скорость падения (1-10)
    property int hue: 85          // тон «дождя» (1-255)
    property bool random: false   // случайные цвета
    property bool smooth: true    // плавная смена тона
    property string fontFamily: "monospace"  // моноширинное семейство шрифта
    property int fontSize: 12                // размер глифа в px (8-32)
    property bool cyrillic: false            // кириллическая палитра глифов
    property bool escOnly: false  // закрывать только по Esc (паритет с апстримом)
}