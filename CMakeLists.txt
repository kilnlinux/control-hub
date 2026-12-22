cmake_minimum_required(VERSION 3.21)
project(kiln-hub VERSION 0.1.0 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)
qt_policy(SET QTP0004 NEW)

# Optional: KWin blur behind the window. Without it the window is solid.
find_package(KF6WindowSystem 6.0 QUIET)

qt_add_executable(kiln-hub hub/main.cpp hub/look.cpp hub/look.h common/runner.cpp common/runner.h)
set_source_files_properties(hub/Tokens.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
# NO_IMPORT_SCAN: imports (Kirigami) resolve at run time; the scan is for static builds.
qt_add_qml_module(kiln-hub URI KilnHub NO_IMPORT_SCAN QML_FILES
    hub/Main.qml hub/Settings.qml hub/Tokens.qml hub/PillButton.qml hub/FilterChip.qml hub/NavItem.qml
    hub/SearchBox.qml hub/ItemRow.qml hub/ItemIcon.qml hub/Notice.qml hub/StatusPill.qml hub/Spinner.qml hub/Glyph.qml
    hub/PerformanceCard.qml)
target_include_directories(kiln-hub PRIVATE common)
target_link_libraries(kiln-hub PRIVATE Qt6::Quick Qt6::QuickControls2)
if(KF6WindowSystem_FOUND)
    target_link_libraries(kiln-hub PRIVATE KF6::WindowSystem)
    target_compile_definitions(kiln-hub PRIVATE HAVE_KWINDOWSYSTEM)
endif()
message(STATUS "Kiln Hub glass (KWin blur): ${KF6WindowSystem_FOUND}")

install(TARGETS kiln-hub RUNTIME DESTINATION bin)
install(FILES data/kiln-hub.desktop DESTINATION share/applications)
