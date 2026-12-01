#!/bin/sh
set -eu
PROJECT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
mkdir -p "$PROJECT_DIR/.runtime/web"
"$PROJECT_DIR/.runtime/Godot.app/Contents/MacOS/Godot" --headless --path "$PROJECT_DIR" --export-release Web "$PROJECT_DIR/.runtime/web/index.html"
cp "$PROJECT_DIR/assets/ui/source-home-background.png" "$PROJECT_DIR/.runtime/web/home-background.png"
exec /usr/bin/python3 "$PROJECT_DIR/tools/serve_web.py"
