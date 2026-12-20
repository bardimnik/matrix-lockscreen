# Дизайн: matrix-plasma-lockscreen как пакет Plasma/Shell

Дата: 2026-12-18. Статус: на утверждении.

## Назначение и зачем

Сейчас дождь — оверрайд системного пакета `org.kde.plasma.desktop`: install.sh
копирует весь системный пакет в `~/.local/share/plasma/shells/`, патчит
`LockScreenUi.qml` и дописывает синглтон в `qmldir`; настройки пишет
`MatrixSettings.qml` через XHR file:// (костыль с переменными окружения).
Цель: сделать проект полноценным пакетом `Plasma/Shell` со своим идентификатором
(`org.bardimnik.matrix`), чтобы:

- гритер грузил наш локскрин по выбору `[Shell] ShellPackage` в `plasmashellrc`
  (механизм `ShellIntegration::defaultShell()` — проверен по исходникам
  kscreenlocker и бинарникам системы);
- настройки проекта появлялись в «Системных параметрах» на странице
  «Экран входа в системе» → «Внешний вид»: KCM `kcm_screenlocker` рендерит
  `config.qml` выбранного пакета оболочки через `KConfigPropertyMap`, значения
  хранит в `kscreenlockerrc` в группе `[Greeter][LnF]`, а гритер отдаёт их
  локскрин-коду как контекстное свойство `config`;
- XHR-костыль и синглтон-заглушка отпали: конфиг становится нативным.

## Цели

- Проект — пакет `Plasma/Shell` с ID `org.bardimnik.matrix`, устанавливаемый и
  снимаемый скриптами; выбор пакета — запись/удаление ключа `ShellPackage`.
- Страница настроек в системных параметрах: слайдеры amount/density/speed/hue,
  чекбоксы random/smooth; значения в `[Greeter][LnF]` `kscreenlockerrc`.
- `MatrixRain.qml` читает настройки нативно (см. «Как»), без синглуна и XHR.

## Не-цели

- Заставка загрузки (splash, страница «Заставка» / `kcm_splashscreen`) — это
  другая сущность (пакеты `Plasma/LookAndFeel`, выбор в `ksplashrc`); не делаем.
- KCM-модуль «своя страница в списке системных параметров» (вариант С) — отложено.
- AUR, авто-переприменение — отложено, по запросу.

## Ограничения

- Идентификатор, пути, команды — только латиница; русский текст — кириллицей,
  без иероглифов (AGENTS.md).
- Пакет обязан нести `X-Plasma-APIVersion >= 2` в `metadata.json` — иначе
  гритер откатится на системный (`verifyPackageApi`).
- Смена глобальной темы может перезаписать `ShellPackage` — лечение: повторный
  `install.sh` (задокументировать в README).
- Полный каталог `contents/lockscreen/` копируется из системного пакета:
  `LockScreenUi.qml` ссылается на соседей (`MainBlock.qml` и др.), минимальный
  набор не грузится (проверено экспериментально).

## Подходы

1. **Пакет `Plasma/Shell` со своим ID (выбран).** Нативный выбор локскрина и
   нативная страница настроек; минимальная работа; риск — перезапись
   `ShellPackage` глобальной темой.
2. Своя KCM-страница в системных параметрах. Больше работы (C++/сборка),
   выбор пакета локскрина всё равно остаётся за `ShellPackage`.
3. Оставить оверрайд + окно настроек. Работает, но нет интеграции; отклонено
   пользователем.

## Как

- `scripts/install.sh`:
  - строит `~/.local/share/plasma/shells/org.bardimnik.matrix/`:
    `metadata.json` (копия системного, изменены `KPlugin.Id`/`Name`,
    `X-Plasma-APIVersion: "2"` сохранён); `contents/lockscreen/` — полная копия
    системного + наши файлы;
  - накладывает `MatrixRain.qml`, `config.qml`, `config.xml`; патчит
    `LockScreenUi.qml` (спрятать обои и часы; в instantiation `MatrixRain`
    вставить привязки `amount: config.amount` и т.д.);
  - `qmldir` не троает для синглуна: `MatrixConfig`-синглтон удаляется из проекта;
  - `kwriteconfig6 --file plasmashellrc --group Shell --key ShellPackage
    org.bardimnik.matrix`.
- `scripts/uninstall.sh`: `rm -rf` каталога пакета;
  `kwriteconfig6 --file plasmashellrc --group Shell --key ShellPackage --delete`.
- `contents/lockscreen/config.xml`: группы как в системном (`<kcfgfile
  name=""/>`, `<group name="General">`), записи: `amount` (int, 26), `density`
  (int, 30), `speed` (int, 6), `hue` (int, 85), `random` (bool, false),
  `smooth` (bool, true).
- `contents/lockscreen/config.qml`: страница для KCM (QQC2-слайдеры/чекбоксы,
  свойства `cfg_*`, как в системном `config.qml`); подписи по-русски.
- `contents/lockscreen/MatrixRain.qml`: свойства становятся «голыми»
  (дефолты = апстримские); привязки к `config.*` вставляет патч
  `LockScreenUi.qml` — так обходится риск резолва контекстного свойства из
  компонента.
- Удаляются: `contents/lockscreen/MatrixConfig.qml`,
  `settings/MatrixSettings.qml`, `scripts/matrix-plasma-settings`
  (окно настроек заменено страницей KCM).
- README/TODO/план синхронизировать.

## Проверка

1. `install.sh` → «Системные параметры» → «Экран входа в системе» →
   «Внешний вид»: видны наши слайдеры; подвигать → «Применить».
2. Meta+L: дождь, значения соответствуют сохранённым; пароль принимает.
3. `kscreenlockerrc` содержит `[Greeter][LnF]` с нашими ключами.
4. `uninstall.sh` → локскрин снова системный; ключ `ShellPackage` удалён.
5. Несколько циклов блокировки; после смены глобальной темы — переустановка.

## Открытые вопросы

- Точный ID пакета: предложен `org.bardimnik.matrix`.
- Оставлять ли в репозитории `settings/` и `assets/glyph.png` (глиф-спрайт
  не используется QML-рендером, но это актив апстрима).