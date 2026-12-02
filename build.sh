#!/usr/bin/env bash
# Build MicGain.app into ~/Applications. No Xcode project, no dependencies.
set -euo pipefail
cd "$(dirname "$0")"

NAME=MicGain
APP="$HOME/Applications/$NAME.app"
ARCHS=(--arch arm64 --arch x86_64)

if pgrep -x "$NAME" >/dev/null; then
    echo "note: $NAME is running; quit and relaunch it to use this build"
fi

BIN_DIR=$(swift build -c release "${ARCHS[@]}" --show-bin-path 2>/dev/null) || true
[ -n "${BIN_DIR:-}" ] || { echo "error: cannot resolve the build path" >&2; exit 1; }

swift build -c release "${ARCHS[@]}"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_DIR/$NAME" "$APP/Contents/MacOS/$NAME"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP" >/dev/null

echo "built: $APP"
lipo -info "$APP/Contents/MacOS/$NAME"
