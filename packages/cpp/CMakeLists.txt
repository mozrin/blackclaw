cmake_minimum_required(VERSION 3.18)
project(blackclaw_census_cpp VERSION 0.1.0 LANGUAGES C CXX)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)
if(NOT TARGET Blackclaw::C)
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/../c/CMakeLists.txt")
        add_subdirectory(../c "${CMAKE_CURRENT_BINARY_DIR}/blackclaw-c")
    else()
        find_package(BlackclawC CONFIG REQUIRED)
    endif()
endif()

add_library(blackclaw_census_cpp INTERFACE)
add_library(Blackclaw::Cpp ALIAS blackclaw_census_cpp)
set_target_properties(blackclaw_census_cpp PROPERTIES EXPORT_NAME Cpp)
target_compile_features(blackclaw_census_cpp INTERFACE cxx_std_17)
target_include_directories(blackclaw_census_cpp INTERFACE
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)
target_link_libraries(blackclaw_census_cpp INTERFACE Blackclaw::C)

install(TARGETS blackclaw_census_cpp EXPORT BlackclawCppTargets)
install(DIRECTORY include/ DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
install(EXPORT BlackclawCppTargets NAMESPACE Blackclaw:: DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/BlackclawCpp)
configure_package_config_file(BlackclawCppConfig.cmake.in
    "${CMAKE_CURRENT_BINARY_DIR}/BlackclawCppConfig.cmake"
    INSTALL_DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/BlackclawCpp
)
write_basic_package_version_file("${CMAKE_CURRENT_BINARY_DIR}/BlackclawCppConfigVersion.cmake"
    COMPATIBILITY SameMinorVersion
)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/BlackclawCppConfig.cmake"
    "${CMAKE_CURRENT_BINARY_DIR}/BlackclawCppConfigVersion.cmake"
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/BlackclawCpp
)
