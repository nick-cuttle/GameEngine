cmake_minimum_required(VERSION 3.16)

project(GameEngine VERSION 0.1.0 LANGUAGES C CXX)

include(GNUInstallDirs)

option(ENGINE_WARNINGS_AS_ERRORS "Treat compiler warnings as errors" ON)
option(BUILD_TESTS "Build engine tests" ON)
# Prefer installed packages, but keep source fetching available for clone-and-build setups.
option(ENGINE_FETCH_DEPENDENCIES "Fetch missing third-party dependencies from source" ON)
option(ENGINE_FAST_LOCAL_BUILD "Favor short local helper-script build time over debug info" OFF)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)

if(ENGINE_FAST_LOCAL_BUILD AND CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
    set(CMAKE_C_FLAGS "${CMAKE_C_FLAGS} -pipe")
    set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -pipe")
    set(CMAKE_C_FLAGS_DEBUG "${CMAKE_C_FLAGS_DEBUG} -g0")
    set(CMAKE_CXX_FLAGS_DEBUG "${CMAKE_CXX_FLAGS_DEBUG} -g0")

    if(NOT APPLE)
        find_program(ENGINE_LLD_LINKER ld.lld)
        if(ENGINE_LLD_LINKER)
            set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -fuse-ld=lld")
        endif()
    endif()
endif()

add_subdirectory(src)

include(CTest)

if(BUILD_TESTING AND BUILD_TESTS)
    add_subdirectory(tests)
endif()
