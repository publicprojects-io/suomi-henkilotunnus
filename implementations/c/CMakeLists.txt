# An alternative to the Makefile:
#   cmake -S . -B build/cmake && cmake --build build/cmake && ctest --test-dir build/cmake
cmake_minimum_required(VERSION 3.16)
project(suomi_henkilotunnus LANGUAGES C)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

add_library(suomi_henkilotunnus STATIC src/suomi_henkilotunnus.c)
target_include_directories(suomi_henkilotunnus PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)
if(NOT MSVC)
  target_compile_options(suomi_henkilotunnus PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion)
endif()

include(CTest)
if(BUILD_TESTING)
  add_executable(test_suomi_henkilotunnus tests/test_suomi_henkilotunnus.c)
  target_link_libraries(test_suomi_henkilotunnus PRIVATE suomi_henkilotunnus)
  if(NOT MSVC)
    target_compile_options(test_suomi_henkilotunnus PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion)
  endif()
  add_test(NAME test_suomi_henkilotunnus COMMAND test_suomi_henkilotunnus)
endif()
