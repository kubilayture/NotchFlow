#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
mkdir -p .build/clang-cache

EXTRA_FLAGS=()
CLT_PLUGIN="/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib"
if [[ -f "$CLT_PLUGIN" ]]; then
    EXTRA_FLAGS+=(-Xswiftc -load-plugin-library -Xswiftc "$CLT_PLUGIN")
fi

CLANG_MODULE_CACHE_PATH="$ROOT_DIR/.build/clang-cache" swift test --disable-sandbox "${EXTRA_FLAGS[@]}"
