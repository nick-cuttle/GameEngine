#!/usr/bin/env sh

# Default build directory is build/Release unless a parameter is provided.
# If the fast multi-config default build exists, prefer its Release executable.
BASE_DIR="${1:-build/Release}"
BIN_DIR="$BASE_DIR/bin"

find_executable() {
    candidate_dir=$1

    if [ -f "$candidate_dir/GameEngine" ]; then
        printf "%s/GameEngine" "$candidate_dir"
        return 0
    fi

    if [ -f "$candidate_dir/GameEngine.exe" ]; then
        printf "%s/GameEngine.exe" "$candidate_dir"
        return 0
    fi

    return 1
}

EXECUTABLE="$(find_executable "$BIN_DIR" || true)"

if [ -z "$1" ] && [ -z "$EXECUTABLE" ]; then
    BASE_DIR="build/MultiConfig"
    BIN_DIR="$BASE_DIR/bin/Release"
    EXECUTABLE="$(find_executable "$BIN_DIR" || true)"
elif [ -z "$EXECUTABLE" ] && [ -d "$BASE_DIR/bin/Release" ]; then
    BIN_DIR="$BASE_DIR/bin/Release"
    EXECUTABLE="$(find_executable "$BIN_DIR" || true)"
fi

# Validate build directory exists
if [ ! -d "$BASE_DIR" ]; then
    echo "Error: build directory does not exist: $BASE_DIR"
    echo "Run ezbuild.sh $BASE_DIR first"
    exit 1
fi

if [ -n "$EXECUTABLE" ] && [ -f "$EXECUTABLE" ]; then
    echo "Running build from $BASE_DIR..."
    echo "Executable: $EXECUTABLE"
    "$EXECUTABLE"
else
    echo "Error: executable not found in $BIN_DIR"
    echo "Expected GameEngine or GameEngine.exe"
    exit 1
fi
