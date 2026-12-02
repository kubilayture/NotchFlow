#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_CONFIG="${1:-release}"
APP_NAME="NotchFlow"
BUNDLE_DIR="$ROOT_DIR/dist/${APP_NAME}.app"
ICON_PATH="$ROOT_DIR/Resources/AppIcon.icns"

cd "$ROOT_DIR"
mkdir -p .build/clang-cache dist Resources

if [[ ! -f "$ICON_PATH" ]]; then
    echo "==> Generating AppIcon.icns..."
    CLANG_MODULE_CACHE_PATH="$ROOT_DIR/.build/clang-cache" swift "$ROOT_DIR/Scripts/generate-icon.swift" "$ROOT_DIR/.build"
    /usr/bin/iconutil -c icns "$ROOT_DIR/.build/AppIcon.iconset" -o "$ICON_PATH"
fi

echo "==> Building ${APP_NAME} (${BUILD_CONFIG})..."
CLANG_MODULE_CACHE_PATH="$ROOT_DIR/.build/clang-cache" swift build -c "$BUILD_CONFIG" --disable-sandbox

BIN_PATH="$ROOT_DIR/.build/${BUILD_CONFIG}/${APP_NAME}"
if [[ ! -x "$BIN_PATH" ]]; then
    BIN_PATH="$(CLANG_MODULE_CACHE_PATH="$ROOT_DIR/.build/clang-cache" swift build -c "$BUILD_CONFIG" --disable-sandbox --show-bin-path)/${APP_NAME}"
fi

echo "==> Assembling ${BUNDLE_DIR}..."
rm -rf "$BUNDLE_DIR"
mkdir -p "$BUNDLE_DIR/Contents/MacOS" \
         "$BUNDLE_DIR/Contents/Resources/tr.lproj" \
         "$BUNDLE_DIR/Contents/Resources/en.lproj"

cp "$BIN_PATH" "$BUNDLE_DIR/Contents/MacOS/${APP_NAME}"
chmod +x "$BUNDLE_DIR/Contents/MacOS/${APP_NAME}"
cp "$ICON_PATH" "$BUNDLE_DIR/Contents/Resources/AppIcon.icns"

cat > "$BUNDLE_DIR/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleLocalizations</key>
    <array>
        <string>tr</string>
        <string>en</string>
    </array>
    <key>CFBundleExecutable</key>
    <string>NotchFlow</string>
    <key>CFBundleIdentifier</key>
    <string>dev.notchflow.app</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>NotchFlow</string>
    <key>CFBundleDisplayName</key>
    <string>NotchFlow</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1.1</string>
    <key>CFBundleVersion</key>
    <string>3</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSCameraUsageDescription</key>
    <string>NotchFlow uses the front camera only while the Mirror tab is open and stops immediately on close.</string>
    <key>NSCalendarsFullAccessUsageDescription</key>
    <string>NotchFlow accesses your calendar to display upcoming meetings and provide 1-tap Join buttons.</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>NotchFlow uses automation to control Spotify/Apple Music playback and toggle macOS Dark/Light Mode.</string>
</dict>
</plist>
EOF

cat > "$BUNDLE_DIR/Contents/Resources/tr.lproj/InfoPlist.strings" <<'EOF'
"NSCameraUsageDescription" = "NotchFlow, çentik içindeki hızlı ön kamera aynası için kameraya yalnızca Ayna sekmesi açıkken erişir.";
"NSCalendarsFullAccessUsageDescription" = "NotchFlow, sıradaki toplantılarınızı göstermek ve tek tıkla katılmanızı sağlamak için takviminize erişir.";
"NSAppleEventsUsageDescription" = "NotchFlow, Spotify ve Apple Music oynatma kontrolleri ile Koyu/Açık Tema geçişi için otomasyon iznine ihtiyaç duyar.";
EOF

cat > "$BUNDLE_DIR/Contents/Resources/en.lproj/InfoPlist.strings" <<'EOF'
"NSCameraUsageDescription" = "NotchFlow uses the front camera only while the Mirror tab is open and stops immediately on close.";
"NSCalendarsFullAccessUsageDescription" = "NotchFlow accesses your calendar to display upcoming meetings and provide 1-tap Join buttons.";
"NSAppleEventsUsageDescription" = "NotchFlow uses automation to control Spotify/Apple Music playback and toggle macOS Dark/Light Mode.";
EOF

echo "==> Ad-hoc signing ${BUNDLE_DIR}..."
codesign --force --deep --sign - "$BUNDLE_DIR"

echo "==> Done: ${BUNDLE_DIR}"
