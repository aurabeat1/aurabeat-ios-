#!/bin/zsh
# Build OpenJOC (openjoc_capi) into AuraBeatKit/Frameworks/OpenJOC.xcframework on macOS.
# Requires: Xcode, rustup, cargo (and optionally cbindgen if headers are not bundled).
#
# Usage:
#   scripts/build-openjoc-xcframework.sh
#   OPENJOC_DIR=/path/to/OpenJOC scripts/build-openjoc-xcframework.sh
set -euo pipefail
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
cd "$(dirname "$0")/.."

OUT_DIR="AuraBeatKit/Frameworks"
XCFRAMEWORK="$OUT_DIR/OpenJOC.xcframework"
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT

if [ -n "${OPENJOC_DIR:-}" ]; then
  SRC="$OPENJOC_DIR"
else
  SRC="$WORK_DIR/OpenJOC"
  git clone --depth 1 https://github.com/chyinan/OpenJOC.git "$SRC"
fi

rustup target add \
  aarch64-apple-ios \
  aarch64-apple-ios-sim \
  x86_64-apple-ios \
  aarch64-apple-darwin \
  x86_64-apple-darwin

pushd "$SRC" >/dev/null

# Build static libraries for iOS device, iOS Simulator, and macOS (for `swift test` on Mac host).
cargo build -p openjoc-capi --release --locked --target aarch64-apple-ios
cargo build -p openjoc-capi --release --locked --target aarch64-apple-ios-sim
cargo build -p openjoc-capi --release --locked --target x86_64-apple-ios
cargo build -p openjoc-capi --release --locked --target aarch64-apple-darwin
cargo build -p openjoc-capi --release --locked --target x86_64-apple-darwin

IOS_LIB="$SRC/target/aarch64-apple-ios/release/libopenjoc_capi.a"
SIM_LIB="$WORK_DIR/sim/libopenjoc_capi.a"
MAC_LIB="$WORK_DIR/mac/libopenjoc_capi.a"
mkdir -p "$(dirname "$SIM_LIB")" "$(dirname "$MAC_LIB")"

lipo -create \
  "$SRC/target/aarch64-apple-ios-sim/release/libopenjoc_capi.a" \
  "$SRC/target/x86_64-apple-ios/release/libopenjoc_capi.a" \
  -output "$SIM_LIB"

lipo -create \
  "$SRC/target/aarch64-apple-darwin/release/libopenjoc_capi.a" \
  "$SRC/target/x86_64-apple-darwin/release/libopenjoc_capi.a" \
  -output "$MAC_LIB"

HEADERS_DIR="$WORK_DIR/include"
mkdir -p "$HEADERS_DIR"
if [ -d "$SRC/include" ]; then
  cp -R "$SRC/include/"* "$HEADERS_DIR/"
elif command -v cbindgen >/dev/null 2>&1; then
  cbindgen --crate openjoc-capi --lang c --output "$HEADERS_DIR/openjoc_capi.h"
else
  echo "Warning: no include/ directory found and cbindgen is not installed; copy openjoc_capi.h manually." >&2
fi

cat > "$HEADERS_DIR/module.modulemap" <<'EOF'
module OpenJOC {
    umbrella "."
    export *
}
EOF

popd >/dev/null

mkdir -p "$OUT_DIR"
rm -rf "$XCFRAMEWORK"
xcodebuild -create-xcframework \
  -library "$IOS_LIB" -headers "$HEADERS_DIR" \
  -library "$SIM_LIB" -headers "$HEADERS_DIR" \
  -library "$MAC_LIB" -headers "$HEADERS_DIR" \
  -output "$XCFRAMEWORK"

echo "Created $XCFRAMEWORK"
