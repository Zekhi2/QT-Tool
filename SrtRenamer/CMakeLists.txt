cmake_minimum_required(VERSION 3.19)

project(SrtRenamer VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(Qt6 REQUIRED COMPONENTS Widgets Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)

# 共享核心业务层（不依赖任何 GUI 框架）
add_library(srt_core STATIC
    core/SrtService.h
    core/SrtService.cpp
)
target_link_libraries(srt_core PUBLIC Qt6::Core)
target_include_directories(srt_core PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/core)

# 目标 1：Qt Widgets 版
qt_add_executable(SrtRenamer
    WIN32
    widgets_app/main.cpp
    widgets_app/MainWindow.h
    widgets_app/MainWindow.cpp
)
target_link_libraries(SrtRenamer PRIVATE srt_core Qt6::Widgets)

# 目标 2：Qt Quick / QML (Material 3) 版
qt_add_executable(SrtRenamerQml
    WIN32
    qml_app/main.cpp
)
set_source_files_properties(qml_app/Main.qml PROPERTIES
    QT_RESOURCE_ALIAS Main.qml
)
set_source_files_properties(qml_app/components/AppTitleBar.qml PROPERTIES
    QT_RESOURCE_ALIAS AppTitleBar.qml
)
qt_add_qml_module(SrtRenamerQml
    URI SrtRenamerQmlApp
    VERSION 1.0
    SOURCES
        qml_app/SrtController.h
        qml_app/SrtController.cpp
    QML_FILES
        qml_app/Main.qml
        qml_app/components/AppTitleBar.qml
)
target_include_directories(SrtRenamerQml PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/qml_app
)
target_link_libraries(SrtRenamerQml PRIVATE
    srt_core
    Qt6::Quick
    Qt6::QuickControls2
)

if(MSVC)
    target_compile_options(srt_core PRIVATE /utf-8 /W4)
    target_compile_options(SrtRenamer PRIVATE /utf-8 /W4)
    target_compile_options(SrtRenamerQml PRIVATE /utf-8 /W4)
endif()

# 方案 1：标准 CMake install 规则（将 Release .exe 导出到仓库外目录）
install(TARGETS SrtRenamer SrtRenamerQml
    RUNTIME DESTINATION .
)

# 单元测试（针对共享核心层）
enable_testing()
add_executable(test_srt_service tests/test_srt_service.cpp)
target_link_libraries(test_srt_service PRIVATE srt_core)
if(MSVC)
    target_compile_options(test_srt_service PRIVATE /utf-8 /W4)
endif()
add_test(NAME SrtServiceTests COMMAND test_srt_service)
