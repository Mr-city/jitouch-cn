#!/bin/bash

# Verifies that every gesture offered by the settings window has a working
# GesturePreviewView animation and actually paints frames. This guards the
# hover-preview regression where the SwiftUI rewrite showed only static icons.
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
build_root="${BUILD_DIR:-$repo_root/build}"
out_dir="$build_root/tests"
mkdir -p "$out_dir"
probe="$out_dir/JTGesturePreviewProbe"

clang -arch arm64 -fno-objc-arc -fobjc-weak -fobjc-exceptions \
    -Wno-deprecated-declarations -I "$repo_root/prefpane" \
    "$repo_root/tools/GesturePreviewProbe.m" \
    "$repo_root/prefpane/GesturePreviewView.m" \
    -framework Cocoa -o "$probe"
"$probe"
