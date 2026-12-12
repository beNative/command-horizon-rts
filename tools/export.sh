#!/usr/bin/env bash
# Complete both exports in an isolated folder before replacing either build.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-godot}"
mkdir -p build/linux build/windows
touch build/.gdignore
stage=$(mktemp -d "$PWD/build/stage-XXXXXXXX")
"$engine" --headless --import
"$engine" --headless --export-release Linux "$stage/CommandHorizon.bin"
"$engine" --headless --export-release Windows "$stage/CommandHorizon.exe"
test -x "$stage/CommandHorizon.bin"
test -s "$stage/CommandHorizon.exe"
install -m 755 tools/launch-linux.sh "$stage/CommandHorizon.x86_64"
mv "$stage/CommandHorizon.bin" "$stage/CommandHorizon.x86_64" build/linux/
mv "$stage/CommandHorizon.exe" build/windows/
rmdir "$stage"
