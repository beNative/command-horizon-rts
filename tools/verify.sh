#!/usr/bin/env bash
# Run from any directory after importing the project with Godot.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-godot}"
"$engine" --headless -s tests/checks.gd
"$engine" --headless -s tests/camera.gd
"$engine" --headless -s tests/movement.gd
"$engine" --headless -s tests/maps.gd
"$engine" --headless -s tests/operations.gd
"$engine" --headless -s tests/facilities.gd
"$engine" --headless -- --smoke
"$engine" --headless -- --atlas-test
"$engine" --headless -s tests/scenario.gd
"$engine" --headless -s tests/bench.gd
"$engine" --headless -s tests/duel.gd
