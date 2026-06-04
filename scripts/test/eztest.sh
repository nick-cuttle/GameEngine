#!/usr/bin/env sh

set -e

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
if [ -f "$SCRIPT_DIR/../core/printHelper.sh" ]; then
    . "$SCRIPT_DIR/../core/printHelper.sh"
else
    . "$SCRIPT_DIR/printHelper.sh"
fi

BUILD_DIR=""
TEST_PATTERN=""
LABEL=""
LIST_TESTS=0

export CTEST_COLOR_DIAGNOSTICS=1

usage() {
    echo "Usage: eztest.sh [build-dir] [options]"
    echo "Example: eztest.sh build/Debug"
    echo "With no build directory, runs build/MultiConfig Debug and Release when present."
    echo "Otherwise, the default falls back to build/Debug first, then build/Release."
    echo ""
    echo "Options:"
    echo "  --test <regex>    Run tests matching a CTest regex"
    echo "  --label <regex>   Run tests with matching CTest labels"
    echo "  --list            List discovered tests"
    echo "  --help            Show this help"
}

# parse paremeters
while [ "$#" -gt 0 ]; do
    case "$1" in
        --test)
            if [ -z "$2" ]; then
                echo "Error: --test requires a regex"
                exit 1
            fi
            TEST_PATTERN="$2"
            shift 2
            ;;
        --label)
            if [ -z "$2" ]; then
                echo "Error: --label requires a regex"
                exit 1
            fi
            LABEL="$2"
            shift 2
            ;;
        --list)
            LIST_TESTS=1
            shift
            ;;
        --help)
            usage
            exit 0
            ;;
        -*)
            echo "Unsupported option: $1"
            usage
            exit 1
            ;;
        *)
            if [ -n "$BUILD_DIR" ]; then
                echo "Unsupported argument: $1"
                usage
                exit 1
            fi
            BUILD_DIR="$1"
            shift
            ;;
    esac
done

run_tests() {
    BUILD_DIR="$1"
    BUILD_CONFIG="$2"

    if [ ! -d "$BUILD_DIR" ]; then
        echo "Error: build directory does not exist: $BUILD_DIR"
        echo "Run ezbuild.sh $BUILD_DIR first"
        exit 1
    fi

    if [ -n "$BUILD_CONFIG" ]; then
        print_status "$COLOR_BLUE" "Building $BUILD_DIR $BUILD_CONFIG unit tests"
        cmake --build "$BUILD_DIR" --config "$BUILD_CONFIG" --target EngineUnitTests
    else
        print_status "$COLOR_BLUE" "Building $BUILD_DIR unit tests"
        cmake --build "$BUILD_DIR" --target EngineUnitTests -- -j$(nproc || echo 8)
    fi

    # --list option
    if [ "$LIST_TESTS" -eq 1 ]; then
        if [ -n "$BUILD_CONFIG" ]; then
            print_status "$COLOR_BLUE" "Listing $BUILD_DIR $BUILD_CONFIG tests"
            ctest --test-dir "$BUILD_DIR" -C "$BUILD_CONFIG" -N
        else
            print_status "$COLOR_BLUE" "Listing $BUILD_DIR tests"
            ctest --test-dir "$BUILD_DIR" -N
        fi
        return
    fi

    if [ -n "$BUILD_CONFIG" ]; then
        print_status "$COLOR_BLUE" "Running $BUILD_DIR $BUILD_CONFIG tests"
    else
        print_status "$COLOR_BLUE" "Running $BUILD_DIR tests"
    fi

    # call correct ctest command based on options
    if [ -n "$TEST_PATTERN" ] && [ -n "$LABEL" ]; then
        if [ -n "$BUILD_CONFIG" ]; then
            ctest --test-dir "$BUILD_DIR" -C "$BUILD_CONFIG" --output-on-failure -R "$TEST_PATTERN" -L "$LABEL"
        else
            ctest --test-dir "$BUILD_DIR" --output-on-failure -R "$TEST_PATTERN" -L "$LABEL"
        fi
    elif [ -n "$TEST_PATTERN" ]; then
        if [ -n "$BUILD_CONFIG" ]; then
            ctest --test-dir "$BUILD_DIR" -C "$BUILD_CONFIG" --output-on-failure -R "$TEST_PATTERN"
        else
            ctest --test-dir "$BUILD_DIR" --output-on-failure -R "$TEST_PATTERN"
        fi
    elif [ -n "$LABEL" ]; then
        if [ -n "$BUILD_CONFIG" ]; then
            ctest --test-dir "$BUILD_DIR" -C "$BUILD_CONFIG" --output-on-failure -L "$LABEL"
        else
            ctest --test-dir "$BUILD_DIR" --output-on-failure -L "$LABEL"
        fi
    else
        if [ -n "$BUILD_CONFIG" ]; then
            ctest --test-dir "$BUILD_DIR" -C "$BUILD_CONFIG" --output-on-failure
        else
            ctest --test-dir "$BUILD_DIR" --output-on-failure
        fi
    fi

    if [ -n "$BUILD_CONFIG" ]; then
        print_status "$COLOR_GREEN" "$BUILD_DIR $BUILD_CONFIG tests passed"
    else
        print_status "$COLOR_GREEN" "$BUILD_DIR tests passed"
    fi
}

# select which types to build
if [ -n "$BUILD_DIR" ]; then
    run_tests "$BUILD_DIR" ""
elif [ -f build/MultiConfig/build.ninja ]; then
    run_tests build/MultiConfig Debug
    run_tests build/MultiConfig Release
else
    run_tests build/Debug ""
    run_tests build/Release ""
fi
