cmake_minimum_required(VERSION 3.19)

project(EdgeConsole VERSION 1.0.0 LANGUAGES CXX)

option(EDGE_TARGET_EMBEDDED "Default EdgeConsole to embedded touch single-window shell" OFF)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(Qt6 REQUIRED COMPONENTS Core Network Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)

# 1. Shared wire protocol (pure Qt6::Core)
add_library(edge_protocol STATIC
    protocol/EdgeProtocol.h
    protocol/EdgeProtocol.cpp
)
target_link_libraries(edge_protocol PUBLIC Qt6::Core)
target_include_directories(edge_protocol PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/protocol)

# 2. L3 Core Daemon library & executable (Zero GUI dependencies!)
add_library(edge_daemon_lib STATIC
    daemon/SystemCollector.h
    daemon/SystemCollector.cpp
    daemon/HardwareBus.h
    daemon/HardwareBus.cpp
    daemon/DaemonServer.h
    daemon/DaemonServer.cpp
)
target_link_libraries(edge_daemon_lib PUBLIC edge_protocol Qt6::Network)
target_include_directories(edge_daemon_lib PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/daemon)

qt_add_executable(edge_daemon
    daemon/main.cpp
)
target_link_libraries(edge_daemon PRIVATE edge_daemon_lib)

# 3. L4 HMI GUI executable (Qt 6 QML + TactileQuick)
set(EDGE_QML_FILES
    app/qml/Main.qml
    app/qml/DesktopShell.qml
    app/qml/EmbeddedShell.qml
    app/qml/AppWorkspace.qml
    app/qml/OverviewPage.qml
    app/qml/BusPage.qml
    app/qml/LogsPage.qml
    app/qml/SettingsPage.qml
)
foreach(f IN LISTS EDGE_QML_FILES)
    get_filename_component(fname "${f}" NAME)
    set_source_files_properties("${f}" PROPERTIES QT_RESOURCE_ALIAS "${fname}")
endforeach()

qt_add_executable(EdgeConsole
    WIN32
    app/main.cpp
    app/IpcClient.h
    app/IpcClient.cpp
    app/EdgeModels.h
    app/EdgeModels.cpp
    app/EdgeController.h
    app/EdgeController.cpp
)

qt_add_qml_module(EdgeConsole
    URI EdgeConsoleApp
    VERSION 1.0
    RESOURCE_PREFIX /qt/qml
    QML_FILES
        ${EDGE_QML_FILES}
)

target_include_directories(EdgeConsole PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/app)
target_link_libraries(EdgeConsole PRIVATE
    edge_protocol
    tactile_quick
    tactile_quickplugin
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Network
)

if(EDGE_TARGET_EMBEDDED)
    target_compile_definitions(EdgeConsole PRIVATE EDGE_TARGET_EMBEDDED=1)
endif()

if(MSVC)
    target_compile_options(edge_protocol PRIVATE /utf-8 /W4)
    target_compile_options(edge_daemon_lib PRIVATE /utf-8 /W4)
    target_compile_options(edge_daemon PRIVATE /utf-8 /W4)
    target_compile_options(EdgeConsole PRIVATE /utf-8 /W4)
endif()

install(TARGETS edge_daemon EdgeConsole
    RUNTIME DESTINATION .
)

# 4. Unit & IPC loopback integration tests
enable_testing()
add_executable(test_edge_ipc
    tests/test_edge_ipc.cpp
    app/IpcClient.h
    app/IpcClient.cpp
)
target_include_directories(test_edge_ipc PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/app)
target_link_libraries(test_edge_ipc PRIVATE edge_daemon_lib)
if(MSVC)
    target_compile_options(test_edge_ipc PRIVATE /utf-8 /W4)
endif()
add_test(NAME EdgeIpcTests COMMAND test_edge_ipc)
