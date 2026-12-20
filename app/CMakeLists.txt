cmake_minimum_required(VERSION 3.21)
project(matrix-lockscreen CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Qml)

qt_add_executable(matrix-settings
    MatrixSettingsBackend.h
    MatrixSettingsBackend.cpp
    main.cpp
)

set_source_files_properties(qml/MatrixConfig.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(matrix-settings
    URI MatrixSettings
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/MatrixRain.qml
        qml/MatrixConfig.qml
    RESOURCE_PREFIX /qt/qml/
)

target_link_libraries(matrix-settings PRIVATE
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Qml
)

install(TARGETS matrix-settings DESTINATION bin)

# Абсолютный путь в Exec: ~/.local/bin не гарантирован в PATH сессии Plasma.
configure_file(matrix-settings.desktop.in
    matrix-settings.desktop @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/matrix-settings.desktop
    DESTINATION share/applications)
