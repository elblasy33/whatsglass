cmake_minimum_required(VERSION 3.22)
project(whatsglass VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core
    Gui
    Qml
    Quick
    QuickControls2
    Widgets
    DBus
)

find_package(KF6WindowSystem REQUIRED)
find_package(KF6GlobalAccel REQUIRED)
find_package(KF6Notifications REQUIRED)

# Locate runtime shared libraries directly (headers are provided via minimal ABI bridge)
find_library(QT6_WEBENGINEQUICK_LIB
    NAMES Qt6WebEngineQuick libQt6WebEngineQuick.so.6
    HINTS /usr/lib/x86_64-linux-gnu /usr/lib64 /usr/lib
    REQUIRED
)

find_library(LAYERSHELLQT_LIB
    NAMES LayerShellQtInterface libLayerShellQtInterface.so.6
    HINTS /usr/lib/x86_64-linux-gnu /usr/lib64 /usr/lib
    REQUIRED
)

qt_add_executable(whatsglass
    src/main.cpp
    src/layershell_bridge.h
    src/widgetcontroller.h
    src/widgetcontroller.cpp
    resources.qrc
)

target_include_directories(whatsglass PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/src
)

target_link_libraries(whatsglass PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Widgets
    Qt6::DBus
    KF6::WindowSystem
    KF6::GlobalAccel
    KF6::Notifications
    ${QT6_WEBENGINEQUICK_LIB}
    ${LAYERSHELLQT_LIB}
)

install(TARGETS whatsglass RUNTIME DESTINATION bin)
