cmake_minimum_required(VERSION 3.21)
project(kiln-hub VERSION 0.1.0 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)
qt_policy(SET QTP0004 NEW)

qt_add_executable(kiln-hub hub/main.cpp common/runner.cpp common/runner.h)
# NO_IMPORT_SCAN: imports (Kirigami) resolve at run time; the scan is for static builds.
qt_add_qml_module(kiln-hub URI KilnHub NO_IMPORT_SCAN QML_FILES hub/Main.qml)
target_include_directories(kiln-hub PRIVATE common)
target_link_libraries(kiln-hub PRIVATE Qt6::Quick Qt6::QuickControls2)

install(TARGETS kiln-hub RUNTIME DESTINATION bin)
install(FILES data/kiln-hub.desktop DESTINATION share/applications)
