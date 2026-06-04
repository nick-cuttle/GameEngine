cmake_minimum_required(VERSION 3.16)

project(GameEngine VERSION 0.1.0 LANGUAGES CXX)

include(GNUInstallDirs)

option(ENGINE_WARNINGS_AS_ERRORS "Treat compiler warnings as errors" ON)
option(BUILD_TESTS "Build engine tests" ON)
# Prefer installed packages, but keep source fetching available for clone-and-build setups.
option(ENGINE_FETCH_DEPENDENCIES "Fetch missing third-party dependencies from source" ON)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)

include(${CMAKE_SOURCE_DIR}/cmake/Dependencies.cmake)
engine_find_or_fetch_sdl3()
engine_find_or_fetch_fmt()
engine_find_or_fetch_spdlog()
engine_find_opengl()

add_subdirectory(src)

option(BUILD_TESTING "Enable testing" ON)
if(BUILD_TESTING)
    enable_testing()
endif()

if(BUILD_TESTING AND BUILD_TESTS)
    add_subdirectory(tests)
endif()
