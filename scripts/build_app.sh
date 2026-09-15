#!/bin/bash
set -e

APP_NAME="Flashy Eyes"
BUNDLE_NAME="Flashy Eyes.app"
EXECUTABLE_NAME="FlashyEyes"
BUILD_DIR=".build/release"
TARGET_DIR="dist"

SDK_FLAGS=()
if [ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ]; then
    SDK_FLAGS=("--sdk" "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk")
fi

echo "🔨 Building Flashy Eyes (Release)..."
swift build -c release "${SDK_FLAGS[@]}"

echo "📦 Creating macOS App Bundle..."
rm -rf "${TARGET_DIR}/${BUNDLE_NAME}"
mkdir -p "${TARGET_DIR}/${BUNDLE_NAME}/Contents/MacOS"
mkdir -p "${TARGET_DIR}/${BUNDLE_NAME}/Contents/Resources"

cp "${BUILD_DIR}/${EXECUTABLE_NAME}" "${TARGET_DIR}/${BUNDLE_NAME}/Contents/MacOS/${EXECUTABLE_NAME}"
chmod +x "${TARGET_DIR}/${BUNDLE_NAME}/Contents/MacOS/${EXECUTABLE_NAME}"

if [ -d "Resources" ]; then
    cp -R Resources/* "${TARGET_DIR}/${BUNDLE_NAME}/Contents/Resources/"
fi

cat <<EOF > "${TARGET_DIR}/${BUNDLE_NAME}/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${EXECUTABLE_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>com.flashyeyes.tracker</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>2.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
    <key>NSAccessibilityUsageDescription</key>
    <string>Flashy Eyes uses accessibility to log active window titles for productivity analysis.</string>
</dict>
</plist>
EOF

if command -v codesign &> /dev/null; then
    echo "🔏 Ad-hoc codesigning ${BUNDLE_NAME}..."
    codesign --force --deep --sign - "${TARGET_DIR}/${BUNDLE_NAME}"
fi

echo "✅ Successfully built: ${TARGET_DIR}/${BUNDLE_NAME}"
