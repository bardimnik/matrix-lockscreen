# matrix-lockscreen — ход работ

План: /home/bardimnik/.opencode/plan/matrix-lockscreen-plan.md

- [x] 1. Переименование: директория → matrix-lockscreen, форк GitHub → matrix-lockscreen, remote origin
- [x] 2. Скелет проекта: структура, LICENSE, README, glyph.png
- [x] 3. Ядро дождя MatrixRain.qml (перенос ScrollMatrixColumn/RandomGlyph/DarkenGlyph)
- [x] 4. Оверрайд локскрина (LockScreenUi + слой MatrixRain), controlled-тест
- [x] 5. Окно настроек MatrixSettings.qml (чистые Qt Quick Controls; конфиг = QML-синглтон MatrixConfig, запись через QFile из приложения настроек)
- [x] 6. Скрипты install.sh / uninstall.sh (полная копия пакета + наложение; qmldir-регистрация синглтона)
- [x] 7. Тест на живой системе: lock → дождь → unlock, несколько циклов (3 цикла, видео проверено; часы скрыты по решению пользователя)
- [x] 8. Откат пакетного варианта Plasma/Shell (коммит 65352b4): оверрайд org.kde.plasma.desktop, ShellPackage удалён
- [x] 9. Отдельное приложение настроек на C++/QtQuick (бэкенд + предпросмотр + install-app.sh, Task 1-3 плана docs/superpowers/plans/2026-12-20-matrix-settings-app.md); ручной цикл включения/выключения — на пользователе
- [x] 10. Переименование в matrix-lockscreen + полноэкранная заставка matrix-screensaver (план docs/superpowers/plans/2026-12-20-matrix-lockscreen-rename-screensaver.md); ручной тест заставки под Wayland — на пользователе
- [x] 11. Шрифт, размер и кириллица (коммит bc8e2f3): fontFamily, fontSize 8-32, cyrillic; предпросмотр растягивается; install.sh сохраняет конфиг и проверяет патч
- [x] 12. Ручная проверка выхода из matrix-screensaver по клавише под Wayland (проверено 21.12.2026)
- [x] 13. Тема окна настроек: светлая/тёмная/как в системе (коммит d72aae3); стиль контролов — Material, тема через Material.theme
- [x] 14. Цифры и спецсимволы в палитрах глифов; «Глифы» 1-(длина палитры)