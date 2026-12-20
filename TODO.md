# matrix-plasma-lockscreen — ход работ

План: /home/bardimnik/.opencode/plan/matrix-plasma-lockscreen-plan.md

- [x] 1. Переименование: директория → matrix-plasma-lockscreen, форк GitHub → matrix-plasma-lockscreen, remote origin
- [x] 2. Скелет проекта: структура, LICENSE, README, glyph.png
- [x] 3. Ядро дождя MatrixRain.qml (перенос ScrollMatrixColumn/RandomGlyph/DarkenGlyph)
- [x] 4. Оверрайд локскрина (LockScreenUi + слой MatrixRain), controlled-тест
- [x] 5. Окно настроек MatrixSettings.qml (чистые Qt Quick Controls; конфиг = QML-синглтон MatrixConfig, запись через XHR PUT)
- [x] 6. Скрипты install.sh / uninstall.sh (полная копия пакета + наложение; qmldir-регистрация синглтона)
- [x] 7. Тест на живой системе: lock → дождь → unlock, несколько циклов (3 цикла, видео проверено; часы скрыты по решению пользователя)
- [x] 8. Пакетный вариант: пакет Plasma/Shell org.bardimnik.matrix, config.qml/config.xml, ShellPackage через kwriteconfig6; XHR-окно настроек удалено
- [ ] 9. Живой тест пакетного варианта: страница в Системных параметрах, Meta+L с изменёнными значениями, kscreenlockerrc [Greeter][LnF]