#!/bin/sh
set -eu

PROJECT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
GODOT="$PROJECT_DIR/.runtime/Godot.app/Contents/MacOS/Godot"

if [ ! -x "$GODOT" ]; then
    echo "Godot is missing from $PROJECT_DIR/.runtime/Godot.app"
    exit 1
fi

"$GODOT" --headless --editor --import --path "$PROJECT_DIR"
exec "$GODOT" --path "$PROJECT_DIR"
