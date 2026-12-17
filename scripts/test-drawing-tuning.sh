#!/bin/bash

# Guards the personal hand-drawing tuning: relaxed close-finger activation,
# longer one-finger arming, gentler pressure and forgiving two-finger motion.
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
build_root="${BUILD_DIR:-$repo_root/build}"
out_dir="$build_root/tests"
mkdir -p "$out_dir"
probe="$out_dir/JTDrawingTuningTests"

clang -arch arm64 -std=c11 -Wall -Wextra -Werror \
    -I "$repo_root/jitouch/Jitouch" \
    "$repo_root/tests/JTDrawingTuningTests.c" -o "$probe"
"$probe"
