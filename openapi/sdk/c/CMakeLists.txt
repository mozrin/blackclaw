cmake_minimum_required(VERSION 3.18)
project(blackclaw_census_c VERSION 0.1.0 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)
find_package(PkgConfig REQUIRED)
pkg_check_modules(CURL REQUIRED IMPORTED_TARGET libcurl>=7.85)
pkg_check_modules(JANSSON REQUIRED IMPORTED_TARGET jansson>=2.12)

add_library(blackclaw_census_c src/census.c src/entities.c src/events.c)
add_library(Blackclaw::C ALIAS blackclaw_census_c)
set_target_properties(blackclaw_census_c PROPERTIES EXPORT_NAME C)
target_compile_features(blackclaw_census_c PRIVATE c_std_11)
target_include_directories(blackclaw_census_c PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)
target_link_libraries(blackclaw_census_c PUBLIC PkgConfig::JANSSON PRIVATE PkgConfig::CURL)

install(TARGETS blackclaw_census_c EXPORT BlackclawCTargets)
install(DIRECTORY include/ DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
install(EXPORT BlackclawCTargets NAMESPACE Blackclaw:: DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/BlackclawC)
configure_package_config_file(BlackclawCConfig.cmake.in
    "${CMAKE_CURRENT_BINARY_DIR}/BlackclawCConfig.cmake"
    INSTALL_DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/BlackclawC
)
write_basic_package_version_file("${CMAKE_CURRENT_BINARY_DIR}/BlackclawCConfigVersion.cmake"
    COMPATIBILITY SameMinorVersion
)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/BlackclawCConfig.cmake"
    "${CMAKE_CURRENT_BINARY_DIR}/BlackclawCConfigVersion.cmake"
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/BlackclawC
)
