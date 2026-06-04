#!/usr/bin/env sh

set -e

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

# call buildHelper.sh to get common build functions and variables
if [ -f "$SCRIPT_DIR/buildHelper.sh" ]; then
    BUILD_HELPER_PATH="$SCRIPT_DIR/buildHelper.sh"
    . "$SCRIPT_DIR/buildHelper.sh"
else
    BUILD_HELPER_PATH="$SCRIPT_DIR/../build/buildHelper.sh"
    . "$SCRIPT_DIR/../build/buildHelper.sh"
fi

build_dir_arg=$1

usage() {
    echo "Usage: ezbuild.sh [build-dir]"
    echo "Example: ezbuild.sh build/Debug"
    echo "With no build directory, builds Debug and Release in build/MultiConfig when Ninja Multi-Config is available."
    echo "Otherwise, the default falls back to build/Debug and build/Release."
    echo "The CMake build type is inferred from Debug or Release in the build directory name."
}

case "$build_dir_arg" in
    --help|-h)
        usage
        exit 0
        ;;
esac

init_build_helper

build() {
    # get build type from directory name, configure if needed, then build
    build_dir=$1
    build_type=$(infer_build_type_from_dir "$build_dir") || exit 1
    configure_log="$build_dir/ezbuild-configure.log"

    if build_needs_configure "$build_dir"; then
        print_status "$COLOR_BLUE" "Configuring $build_dir ($build_type)"
        if ! configure_build "$build_dir" "$build_type" "$configure_log" ""; then
            print_status "$COLOR_RED" "CMake configuration failed for $build_dir. Check the log for details: $configure_log"
            exit 1
        fi
    else
        print_status "$COLOR_BLUE" "Using existing CMake configuration for $build_dir"
    fi

    # Build
    print_status "$COLOR_BLUE" "Building $build_dir"
    build_configured_dir "$build_dir" ""
    print_status "$COLOR_GREEN" "$build_dir build passed"
}

can_use_default_multi_config() {
    if [ "$BUILD_HELPER_GENERATOR" = "Ninja Multi-Config" ]; then
        return 0
    fi

    if [ -n "$ENGINE_CMAKE_GENERATOR" ]; then
        return 1
    fi

    supports_ninja_multi_config
}

build_default_multi_config() {
    build_dir="${ENGINE_MULTI_CONFIG_BUILD_DIR:-build/MultiConfig}"
    configurations="Debug;Release"
    multi_config_args="-DCMAKE_CROSS_CONFIGS=all -DCMAKE_DEFAULT_CONFIGS=$configurations"
    configure_log="$build_dir/ezbuild-configure.log"
    old_generator=$BUILD_HELPER_GENERATOR

    BUILD_HELPER_GENERATOR="Ninja Multi-Config"

    if build_needs_configure "$build_dir"; then
        print_status "$COLOR_BLUE" "Configuring $build_dir ($configurations)"
        if ! configure_multi_config_build "$build_dir" "$configurations" "$configure_log" "$multi_config_args"; then
            print_status "$COLOR_RED" "CMake configuration failed for $build_dir. Check the log for details: $configure_log"
            exit 1
        fi
    else
        print_status "$COLOR_BLUE" "Using existing CMake configuration for $build_dir"
    fi

    print_status "$COLOR_BLUE" "Building $build_dir ($configurations)"
    build_configured_dir "$build_dir" ""
    print_status "$COLOR_GREEN" "$build_dir $configurations build passed"

    BUILD_HELPER_GENERATOR=$old_generator
}

case "$build_dir_arg" in
    "")   # Default to both
        if can_use_default_multi_config; then
            build_default_multi_config
        else
            build build/Debug
            build build/Release
        fi
        ;;
    *)
        build "$build_dir_arg"
        ;;
esac
