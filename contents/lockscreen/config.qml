import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

// Страница настроек «Матричного дождя» для KCM «Экран входа в системе»
// (kcm_screenlocker). KCM рендерит этот файл через ShellConfig.qml,
// подставляя начальные значения как свойства cfg_<имя записи из config.xml>
// и записывая изменения обратно в kscreenlockerrc [Greeter][LnF].
Kirigami.FormLayout {
    id: configForm

    property alias cfg_amount: amountSlider.value
    property int cfg_amountDefault: 26

    property alias cfg_density: densitySlider.value
    property int cfg_densityDefault: 30

    property alias cfg_speed: speedSlider.value
    property int cfg_speedDefault: 6

    property alias cfg_hue: hueSlider.value
    property int cfg_hueDefault: 85

    property alias cfg_random: randomCheckBox.checked
    property bool cfg_randomDefault: false

    property alias cfg_smooth: smoothCheckBox.checked
    property bool cfg_smoothDefault: true

    // Ключи системного пакета (см. config.xml): управления в этой странице
    // нет — часы и медиа скрыты намеренно. Свойства нужны, чтобы
    // ShellConfig.qml видел их как cfg_* и не терял при записи.
    property bool cfg_alwaysShowClock: false
    property bool cfg_alwaysShowClockDefault: false
    property bool cfg_hideClockWhenIdle: false
    property bool cfg_hideClockWhenIdleDefault: false
    property bool cfg_showMediaControls: false
    property bool cfg_showMediaControlsDefault: false

    twinFormLayouts: parentLayout

    QQC2.Slider {
        id: amountSlider
        Kirigami.FormData.label: "Глифов в палитре:"
        from: 1
        to: 26
        stepSize: 1

        KCM.SettingHighlighter {
            highlight: configForm.cfg_amount != configForm.cfg_amountDefault
        }
    }

    QQC2.Slider {
        id: densitySlider
        Kirigami.FormData.label: "Плотность дождя:"
        from: 5
        to: 50
        stepSize: 1

        KCM.SettingHighlighter {
            highlight: configForm.cfg_density != configForm.cfg_densityDefault
        }
    }

    QQC2.Slider {
        id: speedSlider
        Kirigami.FormData.label: "Скорость падения:"
        from: 1
        to: 10
        stepSize: 1

        KCM.SettingHighlighter {
            highlight: configForm.cfg_speed != configForm.cfg_speedDefault
        }
    }

    QQC2.Slider {
        id: hueSlider
        Kirigami.FormData.label: "Тон дождя:"
        from: 1
        to: 255
        stepSize: 1

        KCM.SettingHighlighter {
            highlight: configForm.cfg_hue != configForm.cfg_hueDefault
        }
    }

    QQC2.CheckBox {
        id: randomCheckBox
        Kirigami.FormData.label: "Цвета:"
        text: "Случайные"

        KCM.SettingHighlighter {
            highlight: configForm.cfg_random != configForm.cfg_randomDefault
        }
    }

    QQC2.CheckBox {
        id: smoothCheckBox
        Kirigami.FormData.label: "Тон:"
        text: "Плавная смена"

        KCM.SettingHighlighter {
            highlight: configForm.cfg_smooth != configForm.cfg_smoothDefault
        }
    }
}
