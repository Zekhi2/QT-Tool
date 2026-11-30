cmake_minimum_required(VERSION 3.19)

project(TactileQuickGallery VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)

set(GALLERY_QML_FILES
    qml/Main.qml
    qml/GalleryWorkspace.qml
)
foreach(f IN LISTS GALLERY_QML_FILES)
    get_filename_component(fname "${f}" NAME)
    set_source_files_properties("${f}" PROPERTIES QT_RESOURCE_ALIAS "${fname}")
endforeach()

qt_add_executable(TactileQuickGallery
    WIN32
    main.cpp
)

qt_add_qml_module(TactileQuickGallery
    URI TactileQuickGalleryApp
    VERSION 1.0
    RESOURCE_PREFIX /qt/qml
    QML_FILES
        ${GALLERY_QML_FILES}
)

target_link_libraries(TactileQuickGallery PRIVATE
    tactile_quick
    tactile_quickplugin
    Qt6::Quick
    Qt6::QuickControls2
)

if(MSVC)
    target_compile_options(TactileQuickGallery PRIVATE /utf-8 /W4)
endif()

install(TARGETS TactileQuickGallery
    RUNTIME DESTINATION .
)
