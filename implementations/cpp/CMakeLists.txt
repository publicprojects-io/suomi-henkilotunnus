cmake_minimum_required(VERSION 3.16)

project(suomi_henkilotunnus
  VERSION 0.1.0
  DESCRIPTION "Validate the Personal Identity Code (HETU) of Finland"
  HOMEPAGE_URL "https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/cpp"
  LANGUAGES CXX)

include(GNUInstallDirs)

# The header-only library: link publicprojects::suomi_henkilotunnus to get the include path and C++17.
add_library(suomi_henkilotunnus INTERFACE)
add_library(publicprojects::suomi_henkilotunnus ALIAS suomi_henkilotunnus)
target_include_directories(suomi_henkilotunnus INTERFACE
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>)
target_compile_features(suomi_henkilotunnus INTERFACE cxx_std_17)

# cmake --install puts the header and a package configuration in place, so that
# find_package(suomi_henkilotunnus CONFIG REQUIRED) provides publicprojects::suomi_henkilotunnus.
install(TARGETS suomi_henkilotunnus EXPORT suomi_henkilotunnus-targets)
install(DIRECTORY include/ DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
install(EXPORT suomi_henkilotunnus-targets
  FILE suomi_henkilotunnusConfig.cmake
  NAMESPACE publicprojects::
  DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/suomi_henkilotunnus)

# The tests build only when this is the top-level project, not when it is fetched by another.
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
  option(BUILD_TESTING "Build the tests" ON)
  if(BUILD_TESTING)
    enable_testing()
    add_executable(test_suomi_henkilotunnus tests/test_suomi_henkilotunnus.cpp tests/second_unit.cpp)
    target_link_libraries(test_suomi_henkilotunnus PRIVATE publicprojects::suomi_henkilotunnus)
    set_target_properties(test_suomi_henkilotunnus PROPERTIES CXX_EXTENSIONS OFF)
    if(MSVC)
      target_compile_options(test_suomi_henkilotunnus PRIVATE /W4 /WX /utf-8)
    else()
      target_compile_options(test_suomi_henkilotunnus PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow)
    endif()
    add_test(NAME test_suomi_henkilotunnus COMMAND test_suomi_henkilotunnus)
  endif()
endif()
