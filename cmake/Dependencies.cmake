include_guard(GLOBAL)
include(FetchContent)

# Keep dependency lookup package-manager friendly by trying find_package first, then falling back
# to FetchContent only when the dependency is missing and fallback fetching is enabled.
option(ENGINE_FETCHCONTENT_UPDATES_DISCONNECTED "Skip FetchContent update checks after the first download" ON)
set(FETCHCONTENT_UPDATES_DISCONNECTED ${ENGINE_FETCHCONTENT_UPDATES_DISCONNECTED}
    CACHE BOOL "Skip FetchContent update checks after the first download" FORCE)

function(engine_configure_sdl_fetch_options)
    # The engine currently needs SDL video/windowing, not SDL GPU or Vulkan support.
    if(NOT ENGINE_ENABLE_SDL_GPU)
        set(SDL_GPU OFF CACHE BOOL "Enable SDL GPU support" FORCE)
        set(SDL_RENDER_GPU OFF CACHE BOOL "Enable the SDL GPU render driver" FORCE)
    endif()

    if(NOT ENGINE_ENABLE_SDL_VULKAN)
        set(SDL_VULKAN OFF CACHE BOOL "Enable Vulkan support in SDL" FORCE)
        set(SDL_RENDER_VULKAN OFF CACHE BOOL "Enable the SDL Vulkan render driver" FORCE)
    endif()
endfunction()

function(engine_require_dependency dependency_name dependency_target)
    # Fail with the same guidance regardless of whether lookup or fallback fetching was attempted.
    if(NOT TARGET ${dependency_target})
        message(FATAL_ERROR
            "${dependency_name} was not found. Install it with your package manager, "
            "configure with a package-manager toolchain such as vcpkg, or set "
            "ENGINE_FETCH_DEPENDENCIES=ON to fetch missing dependencies from source."
        )
    endif()
endfunction()

function(engine_find_or_fetch_sdl3)
    option(SDL_FORCE_FETCH "Always fetch SDL from source instead of using find_package" OFF)
    option(ENGINE_ENABLE_SDL_GPU "Enable SDL GPU support when building fetched SDL" OFF)
    option(ENGINE_ENABLE_SDL_VULKAN "Enable SDL Vulkan support when building fetched SDL" OFF)
    option(ENGINE_USE_PKG_CONFIG "Use pkg-config dependency targets when available" ON)

    if(TARGET SDL3::SDL3)
        return()
    endif()

    set(engine_using_vcpkg OFF)
    if(DEFINED CMAKE_TOOLCHAIN_FILE AND CMAKE_TOOLCHAIN_FILE MATCHES "[/\\\\]vcpkg\\.cmake$")
        set(engine_using_vcpkg ON)
    endif()

    if(NOT SDL_FORCE_FETCH AND ENGINE_USE_PKG_CONFIG AND NOT engine_using_vcpkg)
        find_package(PkgConfig QUIET)
        if(PkgConfig_FOUND)
            pkg_check_modules(ENGINE_SDL3 QUIET IMPORTED_TARGET sdl3)
            if(TARGET PkgConfig::ENGINE_SDL3)
                add_library(SDL3::SDL3 INTERFACE IMPORTED)
                set_target_properties(SDL3::SDL3
                    PROPERTIES
                        INTERFACE_LINK_LIBRARIES PkgConfig::ENGINE_SDL3
                )
            endif()
        endif()
    endif()

    # SDL is the heaviest dependency, so prefer an installed package unless explicitly overridden.
    if(NOT TARGET SDL3::SDL3 AND NOT SDL_FORCE_FETCH)
        find_package(SDL3 CONFIG QUIET)
    endif()

    if(NOT TARGET SDL3::SDL3 AND ENGINE_FETCH_DEPENDENCIES)
        engine_configure_sdl_fetch_options()

        FetchContent_Declare(
            SDL3
            GIT_REPOSITORY https://github.com/libsdl-org/SDL.git
            GIT_TAG release-3.4.8
            GIT_SHALLOW TRUE
        )
        FetchContent_MakeAvailable(SDL3)
    endif()

    engine_require_dependency("SDL3" "SDL3::SDL3")
endfunction()

function(engine_find_or_fetch_fmt)
    if(TARGET fmt::fmt)
        return()
    endif()

    find_package(fmt CONFIG QUIET)

    if(NOT TARGET fmt::fmt AND ENGINE_FETCH_DEPENDENCIES)
        FetchContent_Declare(
            fmt
            GIT_REPOSITORY https://github.com/fmtlib/fmt.git
            GIT_TAG 12.1.0
            GIT_SHALLOW TRUE
        )
        FetchContent_MakeAvailable(fmt)
    endif()

    engine_require_dependency("fmt" "fmt::fmt")
endfunction()

function(engine_find_or_fetch_spdlog)
    if(TARGET spdlog::spdlog)
        return()
    endif()

    find_package(spdlog CONFIG QUIET)

    if(NOT TARGET spdlog::spdlog AND ENGINE_FETCH_DEPENDENCIES)
        # Reuse the engine's fmt dependency instead of letting fetched spdlog bring its own copy.
        set(SPDLOG_FORCE_FETCH ON CACHE BOOL "Force fetching bundled spdlog dependencies" FORCE)
        set(SPDLOG_FMT_EXTERNAL ON CACHE BOOL "Use external fmt library" FORCE)

        FetchContent_Declare(
            spdlog
            GIT_REPOSITORY https://github.com/gabime/spdlog.git
            GIT_TAG v1.17.0
            GIT_SHALLOW TRUE
        )
        FetchContent_MakeAvailable(spdlog)
    endif()

    engine_require_dependency("spdlog" "spdlog::spdlog")
endfunction()

function(engine_find_opengl)
    option(ENGINE_USE_PKG_CONFIG "Use pkg-config dependency targets when available" ON)

    if(TARGET OpenGL::GL)
        return()
    endif()

    set(engine_using_vcpkg OFF)
    if(DEFINED CMAKE_TOOLCHAIN_FILE AND CMAKE_TOOLCHAIN_FILE MATCHES "[/\\\\]vcpkg\\.cmake$")
        set(engine_using_vcpkg ON)
    endif()

    if(ENGINE_USE_PKG_CONFIG AND NOT engine_using_vcpkg)
        find_package(PkgConfig QUIET)
        if(PkgConfig_FOUND)
            pkg_check_modules(ENGINE_OPENGL QUIET IMPORTED_TARGET gl)
            if(TARGET PkgConfig::ENGINE_OPENGL)
                add_library(OpenGL::GL INTERFACE IMPORTED)
                set_target_properties(OpenGL::GL
                    PROPERTIES
                        INTERFACE_LINK_LIBRARIES PkgConfig::ENGINE_OPENGL
                )
            endif()
        endif()
    endif()

    if(NOT TARGET OpenGL::GL)
        find_package(OpenGL REQUIRED)
    endif()

    engine_require_dependency("OpenGL" "OpenGL::GL")
endfunction()

function(engine_find_or_fetch_catch2)
    if(TARGET Catch2::Catch2WithMain)
        return()
    endif()

    find_package(Catch2 3 CONFIG QUIET)

    if(NOT TARGET Catch2::Catch2WithMain AND ENGINE_FETCH_DEPENDENCIES)
        FetchContent_Declare(
            Catch2
            GIT_REPOSITORY https://github.com/catchorg/Catch2.git
            GIT_TAG v3.14.0
            GIT_SHALLOW TRUE
        )
        FetchContent_MakeAvailable(Catch2)
        list(APPEND CMAKE_MODULE_PATH ${catch2_SOURCE_DIR}/extras)
    elseif(Catch2_DIR)
        # Packaged Catch2 exports Catch.cmake beside Catch2Config.cmake; include(Catch) needs this.
        list(APPEND CMAKE_MODULE_PATH ${Catch2_DIR})
    endif()

    set(CMAKE_MODULE_PATH ${CMAKE_MODULE_PATH} PARENT_SCOPE)
    engine_require_dependency("Catch2" "Catch2::Catch2WithMain")
endfunction()
