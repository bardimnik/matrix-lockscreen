cmake_minimum_required(VERSION 3.21)
project(matrix-lockscreen CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Qml)

# Один QML-модуль MatrixSettings на оба бинаря. Дублировать модуль
# с тем же URI в двух исполняемых файлах нельзя: qt_add_qml_module
# для них ломает резолв loadFromModule. Поэтому модуль — статическая
# библиотека, линкуемая обоими таргетами.
set_source_files_properties(qml/MatrixConfig.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_library(matrix_qml STATIC)

qt_add_qml_module(matrix_qml
    URI MatrixSettings
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/Screensaver.qml
        qml/MatrixRain.qml
        qml/MatrixConfig.qml
    RESOURCE_PREFIX /qt/qml/
    NO_PLUGIN
)

target_link_libraries(matrix_qml PUBLIC
    Qt6::Quick
    Qt6::Qml
)

qt_add_executable(matrix-settings
    MatrixSettingsBackend.h
    MatrixSettingsBackend.cpp
    main.cpp
)

target_link_libraries(matrix-settings PRIVATE
    matrix_qml
    Qt6::QuickControls2
)

install(TARGETS matrix-settings DESTINATION bin)

# Абсолютный путь в Exec: ~/.local/bin не гарантирован в PATH сессии Plasma.
configure_file(matrix-settings.desktop.in
    matrix-settings.desktop @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/matrix-settings.desktop
    DESTINATION share/applications)

qt_add_executable(matrix-screensaver
    MatrixSettingsBackend.h
    MatrixSettingsBackend.cpp
    main_screensaver.cpp
)

target_link_libraries(matrix-screensaver PRIVATE
    matrix_qml
)

install(TARGETS matrix-screensaver DESTINATION bin)
