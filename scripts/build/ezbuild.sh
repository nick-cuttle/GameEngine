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

build_dir_arg=""
build_all=0
build_tests=OFF

usage() {
    echo "Usage: ezbuild.sh [options] [build-dir]"
    echo "Example: ezbuild.sh build/Debug"
    echo "With no build directory, builds build/Debug."
    echo "The CMake build type is inferred from Debug or Release in the build directory name."
    echo ""
    echo "Options:"
    echo "  --all      Build build/Debug and build/Release"
    echo "  --tests    Include unit test targets"
    echo "  --help     Show this help"
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --all)
            build_all=1
            shift
            ;;
        --tests)
            build_tests=ON
            shift
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        -*)
            echo "Unsupported option: $1"
            usage
            exit 1
            ;;
        *)
            if [ -n "$build_dir_arg" ]; then
                echo "Unsupported argument: $1"
                usage
                exit 1
            fi
            build_dir_arg=$1
            shift
            ;;
    esac
done

if [ "$build_all" -eq 1 ] && [ -n "$build_dir_arg" ]; then
    echo "--all cannot be combined with a build directory"
    usage
    exit 1
fi

init_build_helper

build() {
    # get build type from directory name, configure, then build
    build_dir=$1
    build_type=$(infer_build_type_from_dir "$build_dir") || exit 1
    configure_log="$build_dir/ezbuild-configure.log"

    # Configure build
    print_status "$COLOR_BLUE" "Configuring $build_dir ($build_type)"
    extra_cmake_args=""
    extra_cmake_args="$(append_cmake_definition BUILD_TESTS "$build_tests" "$extra_cmake_args")"
    extra_cmake_args="$(append_cmake_definition BUILD_TESTING "$build_tests" "$extra_cmake_args")"
    extra_cmake_args="$(append_cmake_definition ENGINE_FAST_LOCAL_BUILD ON "$extra_cmake_args")"
    if ! configure_build "$build_dir" "$build_type" "$configure_log" "$extra_cmake_args"; then
        print_status "$COLOR_RED" "CMake configuration failed for $build_dir. Check the log for details: $configure_log"
        exit 1
    fi

    # Build
    print_status "$COLOR_BLUE" "Building $build_dir"
    build_configured_dir "$build_dir" ""
    print_status "$COLOR_GREEN" "$build_dir build passed"
}

case "$build_dir_arg" in
    "")
        if [ "$build_all" -eq 1 ]; then
            build build/Debug
            build build/Release
        else
            build build/Debug
        fi
        ;;
    *)
        build "$build_dir_arg"
        ;;
esac
