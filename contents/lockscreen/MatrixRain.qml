import QtQuick

/*
    MatrixRain — рендер «матричного дождя» для локскрина Plasma.

    Алгоритм — прямое следование оригинальному src/main.c (апстрим
    J Brown 2003 / Henry++ 2011-2026, GPL-2.0-or-later):

      - Состояние ячейки = упаковка GLYPH из оригинала: интенсивность
        (0..MAX_INTENSITY) + индекс глифа. В QML это объект { intensity,
        glyphIdx };
      - scrollColumn() — порт ScrollMatrixColumn(): вставка нового глифа
        внизу «прогона», затемнение хвоста, смена состояния колонки по
        run_length, «blip» (капля) движется вниз со скоростью x2;
      - randomizeColumn() — порт RandomMatrixColumn(): до 16 случайных
        пересосов индекс глифа в ячейках с интенсивностью >= MAX_INTENSITY-1;
      - интервал тикера = ((SPEED_MAX - speed) + SPEED_MIN) * 10 (оригинал:
        SetTimer в WM_NCCREATE);
      - тон через HSL (оригинал: HSLtoRGB/MakeBitmap перекрашивает спрайт
        глифов под текущий тон).

    Отличия от оригинала (осознанные):
      - вместо GDI-спрайта глифы рисуются текстом (шрифт) — в спрайте
        оригинала катакана, здесь латиница и цифры;
      - нет частичной отрисовки (GLYPH_REDRAW) — канвас перерисовывается
      - целиком, что для локскрина не критично;
      - настройка escOnly не применяется: на локскрине экран закрывает
        ввод пароля, а не клавиша;
      - при random=true тон берётся на ячейку, а не общий на весь дождь
        (в оригинале MakeBitmap перекрашивает весь спрайт одним new_hue):
        smooth — общий тон дрейфует, как в оригинале, плюс сдвиг ±24
        на ячейку; без smooth — независимый случайный тон на ячейку.
*/
Item {
    id: root

    // ---- Настройки (источник — синглтон MatrixConfig из qmldir) ----
    property int amount: MatrixConfig.amount      // глифов в палитре, 1-(длина активной палитры)
    property int density: MatrixConfig.density    // плотность дождя, 5-50 (DENSITY_MIN/MAX)
    property int speed: MatrixConfig.speed        // скорость падения, 1-10 (SPEED_MIN/MAX)
    property int hue: MatrixConfig.hue            // тон, 1-255 (HUE_MIN/MAX)
    property bool random: MatrixConfig.random     // случайные цвета (Random)
    property bool smooth: MatrixConfig.smooth     // плавная смена тона (RandomSmoothTransition)
    property string fontFamily: MatrixConfig.fontFamily || "monospace"  // моноширинное семейство
    property int fontSize: (MatrixConfig.fontSize > 0) ? MatrixConfig.fontSize : 12  // размер глифа в px
    property bool cyrillic: MatrixConfig.cyrillic || false  // кириллическая палитра
    property bool escOnly: MatrixConfig.escOnly || false  // не используется на локскрине, см. шапку

    // ---- Константы оригинала (src/main.h) ----
    // Размер ячейки следует за fontSize (оригинал: фиксированные 14×14,
    // здесь 14 = fontSize по умолчанию 12 + 2 px запаса).
    readonly property int glyphW: fontSize + 2
    readonly property int glyphH: fontSize + 2
    readonly property int maxIntensity: 5     // MAX_INTENSITY
    readonly property int amountMin: 1        // AMOUNT_MIN
    readonly property int amountMax: 26       // AMOUNT_MAX
    readonly property int densityMin: 5       // DENSITY_MIN
    readonly property int densityMax: 50      // DENSITY_MAX
    readonly property int speedMin: 1         // SPEED_MIN
    readonly property int speedMax: 10        // SPEED_MAX
    readonly property int hueMin: 1           // HUE_MIN
    readonly property int hueMax: 255         // HUE_MAX

    // Палитры глифов. Оригинал брал индекс = rand % amount, т.е. использовал
    // первые `amount` глифов спрайта; здесь первые `amount` символов строки.
    // Кириллическая палитра — расширение: нужны шрифт с кириллицей и
    // включённый флаг cyrillic (например, DejaVu Sans Mono, Hack).
    // Спецсимволы одинаковы в обеих палитрах; их количество (kSymbolGlyphCount)
    // дублируется в MatrixSettingsBackend.cpp — держать в синхроне.
    readonly property string glyphSymbols: "!@#$%^&*()-_=+[]{};:,.<>?/|~"
    readonly property string latinGlyphs: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789" + glyphSymbols
    readonly property string cyrillicGlyphs: "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя0123456789" + glyphSymbols
    readonly property string glyphs: cyrillic ? cyrillicGlyphs : latinGlyphs

    // ---- Состояние ----
    // Колонки: массив объектов { cells: [{intensity, glyphIdx}], rows,
    //   countdown, state, runLength, blipLength, blipPos, started }
    property var columns: []
    property int numCols: 0
    property int numRows: 0
    property real currentHue: hue
    property int frame: 0
    // Кэш базовых цветов по тону 0..255 (s=100, l=50) — строится один раз.
    property var huePalette: []

    function randomHue() {
        return hueMin + Math.floor(Math.random() * (hueMax - hueMin + 1))
    }

    // Сдвиг тона ячейки относительно общего тона (только для smooth).
    function randomHueOffset() {
        return Math.floor(Math.random() * 49) - 24
    }

    function hueColor(h) {
        if (huePalette.length === 0) {
            var palette = []
            for (var i = 0; i <= hueMax; i++)
                palette.push(hslToRgb(i, 100, 50))
            huePalette = palette
        }
        return huePalette[((h % (hueMax + 1)) + (hueMax + 1)) % (hueMax + 1)]
    }

    onWidthChanged: rebuild()
    onHeightChanged: rebuild()
    onAmountChanged: rebuild()
    onFontSizeChanged: rebuild()
    Component.onCompleted: rebuild()

    function rebuild() {
        if (width <= 0 || height <= 0)
            return
        numCols = Math.floor(width / glyphW)
        numRows = Math.floor(height / glyphH)
        var cols = []
        for (var x = 0; x < numCols; x++)
            cols.push(newColumn())
        columns = cols
    }

    // Порт инициализации колонок из CreateMatrix()
    function newColumn() {
        var cells = []
        for (var y = 0; y < numRows; y++)
            cells.push({ intensity: 0, glyphIdx: 0, hue: randomHue(), hueOffset: randomHueOffset() })
        return {
            cells: cells,
            rows: numRows,
            countdown: Math.floor(Math.random() * 100),
            state: Math.floor(Math.random() * 2),
            runLength: Math.floor(Math.random() * 20) + 3,
            blipLength: numRows,
            blipPos: 0,
            started: false
        }
    }

    // Порт ScrollMatrixColumn()
    function scrollColumn(col) {
        // ждём разрешённой прокрутки (оригинал: column->is_started)
        if (!col.started) {
            if (--col.countdown <= 0)
                col.started = true
            return
        }

        // «затравка» прогона глифов (оригинал: last_glyph = state ? 0 : MAX_INTENSITY << 8)
        var lastIntensity = col.state ? 0 : maxIntensity

        for (var y = 0; y < col.rows; y++) {
            var cell = col.cells[y]
            var ci = cell.intensity

            // низ «прогона»: вставить новый глиф, продлить прогон вниз
            if (ci < lastIntensity && ci === 0) {
                cell.intensity = maxIntensity - 1
                cell.glyphIdx = Math.floor(Math.random() * amount)
                cell.hue = randomHue()
                cell.hueOffset = randomHueOffset()
                y += 1
            }
            // верх «прогона»: гасить хвост, пока он не исчезнет
            else if (ci > lastIntensity) {
                if (cell.intensity > 0)
                    cell.intensity -= 1
                // только что погасили последний глиф прогона — пропустить
                // следующий, чтобы весь прогон не потускнел сразу
                if (ci === maxIntensity - 1)
                    y++
            }

            if (y < col.rows)
                lastIntensity = col.cells[y].intensity
        }

        // смена состояния колонки по истечении run_length
        if (--col.runLength <= 0) {
            var d = densityMax - density + densityMin
            col.state = col.state ? 0 : 1
            if (col.state)
                col.runLength = Math.floor(Math.random() * (3 * d / 2)) + densityMin
            else
                col.runLength = Math.floor(Math.random() * (densityMax + 1 - d)) + (densityMin * 2)
        }

        // «blip» движется вниз со скоростью x2 (оригинал: blip_pos += 2)
        col.blipPos += 2
        if (col.blipPos >= col.blipLength) {
            col.blipLength = col.rows + Math.floor(Math.random() * 50)
            col.blipPos = 0
        }
    }

    // Порт RandomMatrixColumn(): до 16 пересосов индексов глифа
    function randomizeColumn(col) {
        var y = 0
        for (var i = 1; i < 16; i++) {
            // найти ячейку с интенсивностью >= MAX_INTENSITY - 1
            while (y < col.rows && col.cells[y].intensity < maxIntensity - 1)
                y += 1
            if (y >= col.rows)
                break
            var r = Math.floor(Math.random() * 0x7FFFFFFF)
            col.cells[y].glyphIdx = r % amount
            col.cells[y].hue = randomHue()
            col.cells[y].hueOffset = randomHueOffset()
            y += r % 10
        }
    }

    // Порт HSLtoRGB(): h 0-255 (оригинал: WORD), s/l 0-100
    function hslToRgb(h, s, l) {
        var hn = h / hueMax
        var sn = s / 100
        var ln = l / 100
        var c = (1 - Math.abs(2 * ln - 1)) * sn
        var hp = hn * 6
        var x = c * (1 - Math.abs((hp % 2) - 1))
        var r = 0, g = 0, b = 0
        if (hp < 1) { r = c; g = x }
        else if (hp < 2) { r = x; g = c }
        else if (hp < 3) { g = c; b = x }
        else if (hp < 4) { g = x; b = c }
        else if (hp < 5) { r = x; b = c }
        else { r = c; b = x }
        var m = ln - c / 2
        return Qt.rgba(r + m, g + m, b + m, 1)
    }

    // Порт DecodeMatrix(): тон + шаг всех колонок
    function tick() {
        frame++

        // тон (оригинал: новый тон вычисляется после отрисовки колонок)
        if (random) {
            if (smooth) {
                currentHue = (currentHue >= hueMax) ? hueMin : currentHue + 1
            } else if (frame % 2) {
                currentHue = hueMin + Math.floor(Math.random() * (hueMax - hueMin))
            }
        } else {
            currentHue = hue
        }

        for (var x = 0; x < numCols; x++) {
            var col = columns[x]
            randomizeColumn(col)
            scrollColumn(col)
        }
    }

    // Позиции «ярко головы» blip (оригинал: RedrawMatrixColumn повышает
    // интенсивность ячеек blip_pos+0/+1/+8/+9 до MAX_INTENSITY)
    function isBlipCell(col, y) {
        var b = col.blipPos
        return y === b || y === b + 1 || y === b + 8 || y === b + 9
    }

    // ---- Основной цикл ----
    // Интервал как в оригинале: ((SPEED_MAX - speed) + SPEED_MIN) * 10 мс,
    // но не ниже 16 мс: таймеры QML точнее не работают.
    Timer {
        id: ticker
        interval: Math.max(16, ((root.speedMax - root.speed) + root.speedMin) * 10)
        running: root.width > 0
        repeat: true
        onTriggered: root.tick()
    }

    // ---- Отрисовка ----
    Canvas {
        id: canvas
        anchors.fill: parent
        // Сглаживание включено: бимэп-шрифты (например, Terminus)
        // без него при 12 px почти не видны.
        antialiasing: true

        onPaint: {
            var ctx = getContext("2d")
            ctx.fillStyle = "black"
            ctx.fillRect(0, 0, width, height)

            var glyphs = root.glyphs
            // Семейство в кавычках: имена с пробелами («DejaVu Sans Mono»)
            // без них Canvas не разбирает; пустое/отсутствующее — monospace.
            var font = root.fontSize + "px \"" + (root.fontFamily || "monospace") + "\""
            ctx.font = font

            for (var x = 0; x < root.numCols; x++) {
                var col = root.columns[x]
                if (!col)
                    continue
                for (var y = 0; y < col.rows; y++) {
                    var cell = col.cells[y]
                    if (cell.intensity <= 0)
                        continue
                    // яркая «голова» blip (порт RedrawMatrixColumn)
                    var intensity = cell.intensity
                    if (intensity >= root.maxIntensity - 1 && root.isBlipCell(col, y))
                        intensity = root.maxIntensity
                    // интенсивность 0..5 → яркость 0.2..1.0
                    var a = 0.2 + 0.8 * (intensity / root.maxIntensity)
                    // Тон ячейки: при random — собственный (smooth: общий
                    // дрейфующий тон ± сдвиг ячейки), иначе единый currentHue.
                    var h = root.currentHue
                    if (root.random) {
                        if (root.smooth)
                            h = root.currentHue + (cell.hueOffset || 0)
                        else
                            h = cell.hue || root.currentHue
                    }
                    var base = root.hueColor(h)
                    ctx.fillStyle = Qt.rgba(base.r * a, base.g * a, base.b * a, 1)
                    var ch = glyphs.charAt(cell.glyphIdx % glyphs.length)
                    ctx.fillText(ch, x * root.glyphW, (y + 1) * root.glyphH - 2)
                }
            }
        }
    }

    // перерисовка на каждый кадр
    Connections {
        target: root
        function onFrameChanged() { canvas.requestPaint() }
    }
}