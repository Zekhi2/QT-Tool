cmake_minimum_required(VERSION 3.19)

option(TACTILE_QUICK_BUILD_GALLERY "Build standalone TactileQuickGallery showcase app" ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 QuickTest)
qt_standard_project_setup(REQUIRES 6.5)

set(TQ_QML_FILES
    qml/TqTheme.qml
    qml/TqMotion.qml
    qml/TqUiProfile.qml
    qml/TqOverlayManager.qml
    qml/TqIcon.qml
    qml/TqElevation.qml
    qml/TqFocusRing.qml
    qml/TqRipple.qml
    qml/TqAnimatedNumber.qml
    qml/TqRadialProgress.qml
    qml/TqProgressBar.qml
    qml/TqDivider.qml
    qml/TqSectionHeader.qml
    qml/TqButton.qml
    qml/TqIconButton.qml
    qml/TqFab.qml
    qml/TqCheckBox.qml
    qml/TqRadioButton.qml
    qml/TqSlider.qml
    qml/TqScrollBar.qml
    qml/TqScrollArea.qml
    qml/TqFloatingSectionPill.qml
    qml/TqStreamListView.qml
    qml/TqCard.qml
    qml/TqBadge.qml
    qml/TqListItem.qml
    qml/TqTable.qml
    qml/TqTextField.qml
    qml/TqInputField.qml
    qml/TqTextArea.qml
    qml/TqMaskedInput.qml
    qml/TqPasswordField.qml
    qml/TqNumberInput.qml
    qml/TqSearchBar.qml
    qml/TqTimeInput.qml
    qml/TqKeypad.qml
    qml/TqToggle.qml
    qml/TqPillTabs.qml
    qml/TqFolderTabs.qml
    qml/TqDropdown.qml
    qml/TqComboBox.qml
    qml/TqSideNavButton.qml
    qml/TqSlideCollapse.qml
    qml/TqFollowSlideWrap.qml
    qml/TqFadeWrap.qml
    qml/TqReorderList.qml
    qml/TqSparkline.qml
    qml/TqTooltip.qml
    qml/TqPopupMenu.qml
    qml/TqPageTransition.qml
    qml/TqLayerStack.qml
    qml/TqPanelHost.qml
    qml/TqDrawer.qml
    qml/TqBottomSheet.qml
    qml/TqSplitLayout.qml
    qml/TqSkeleton.qml
    qml/TqSwipeItem.qml
    qml/TqToastHost.qml
    qml/TqDesktopChrome.qml
    qml/TqWindowFrame.qml
)

set_source_files_properties(
    qml/TqTheme.qml
    qml/TqMotion.qml
    qml/TqUiProfile.qml
    qml/TqOverlayManager.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE
)

foreach(f IN LISTS TQ_QML_FILES)
    get_filename_component(fname "${f}" NAME)
    set_source_files_properties("${f}" PROPERTIES QT_RESOURCE_ALIAS "${fname}")
endforeach()

qt_add_library(tactile_quick STATIC)
qt_add_qml_module(tactile_quick
    URI TactileQuick
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/TactileQuick"
    RESOURCE_PREFIX /qt/qml
    QML_FILES
        ${TQ_QML_FILES}
    RESOURCES
        assets/shadow_md.png
        assets/shadow_lg.png
)

target_link_libraries(tactile_quick PUBLIC
    Qt6::Quick
    Qt6::QuickControls2
)

if(MSVC)
    target_compile_options(tactile_quick PRIVATE /utf-8 /W4)
endif()

if(TACTILE_QUICK_BUILD_GALLERY)
    add_subdirectory(gallery)
endif()

enable_testing()
add_executable(test_tactile_quick_qml tests/test_tactile_quick_qml.cpp)
target_link_libraries(test_tactile_quick_qml PRIVATE
    tactile_quick
    tactile_quickplugin
    Qt6::Quick
    Qt6::QuickControls2
)
target_compile_definitions(test_tactile_quick_qml PRIVATE
    TACTILE_QUICK_QML_DIR="${CMAKE_CURRENT_SOURCE_DIR}/qml"
)
if(MSVC)
    target_compile_options(test_tactile_quick_qml PRIVATE /utf-8 /W4)
endif()
add_test(NAME TactileQuickQmlTests COMMAND test_tactile_quick_qml)
set_tests_properties(TactileQuickQmlTests PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
)

add_executable(test_tactile_quick_interactions tests/test_tactile_quick_interactions.cpp)
target_link_libraries(test_tactile_quick_interactions PRIVATE
    tactile_quick
    tactile_quickplugin
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::QuickTest
)
target_compile_definitions(test_tactile_quick_interactions PRIVATE
    QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}/tests/qml"
)
if(MSVC)
    target_compile_options(test_tactile_quick_interactions PRIVATE /utf-8 /W4)
endif()
add_test(NAME TactileQuickInteractionTests COMMAND test_tactile_quick_interactions)
set_tests_properties(TactileQuickInteractionTests PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
)
