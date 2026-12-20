cmake_minimum_required(VERSION 3.21)
project(matrix-plasma-settings CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Qml)

qt_add_executable(matrix-plasma-settings
    MatrixSettingsBackend.h
    MatrixSettingsBackend.cpp
    main.cpp
)

set_source_files_properties(qml/MatrixConfig.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(matrix-plasma-settings
    URI MatrixPlasmaSettings
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/MatrixRain.qml
        qml/MatrixConfig.qml
    RESOURCE_PREFIX /qt/qml/
)

target_link_libraries(matrix-plasma-settings PRIVATE
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Qml
)

install(TARGETS matrix-plasma-settings DESTINATION bin)

# Абсолютный путь в Exec: ~/.local/bin не гарантирован в PATH сессии Plasma.
configure_file(matrix-plasma-settings.desktop.in
    matrix-plasma-settings.desktop @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/matrix-plasma-settings.desktop
    DESTINATION share/applications)
