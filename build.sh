#!/usr/bin/env bash
set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

APP_NAME="Kapsa"
BUNDLE_DIR="$PROJECT_DIR/build/${APP_NAME}.app"
CACHE_DIR="/tmp/swift_cache_archiver"

echo "=== Сборка ${APP_NAME} для macOS (Multi-threading, Verification, Notifications) ==="

mkdir -p "$CACHE_DIR"
mkdir -p "$PROJECT_DIR/build"
rm -rf "$BUNDLE_DIR"
mkdir -p "$BUNDLE_DIR/Contents/MacOS"
mkdir -p "$BUNDLE_DIR/Contents/Resources"

# 1. Compile Swift sources
echo "[1/4] Компиляция Swift исходников..."
SWIFT_FILES=(
    Sources/App.swift
    Sources/Theme/Theme.swift
    Sources/Models/ArchiveFormat.swift
    Sources/Models/ArchiveMode.swift
    Sources/Models/CompressionLevel.swift
    Sources/Models/ProcessItem.swift
    Sources/Services/Logger.swift
    Sources/Services/Localization.swift
    Sources/Services/NotificationManager.swift
    Sources/Services/ProcessRunner.swift
    Sources/Services/CancellationToken.swift
    Sources/Services/ArchiverEngine.swift
    Sources/Views/Components/HeroDropZoneView.swift
    Sources/Views/Components/FormatSelectorView.swift
    Sources/Views/ProgressSheetView.swift
    Sources/Views/MainView.swift
)

swiftc -O \
    -target arm64-apple-macosx13.0 \
    -disable-sandbox \
    -module-cache-path "$CACHE_DIR" \
    -parse-as-library \
    "${SWIFT_FILES[@]}" \
    -o "$BUNDLE_DIR/Contents/MacOS/$APP_NAME"

# 2. Copy Resources & Info.plist
echo "[2/4] Копирование ресурсов и Info.plist..."
cp Resources/Info.plist "$BUNDLE_DIR/Contents/Info.plist"

if [ -f Resources/7za ]; then
    cp Resources/7za "$BUNDLE_DIR/Contents/Resources/7za"
    chmod +x "$BUNDLE_DIR/Contents/Resources/7za"
fi

if [ -f Resources/AppIcon.icns ]; then
    cp Resources/AppIcon.icns "$BUNDLE_DIR/Contents/Resources/AppIcon.icns"
fi

# 3. Ad-hoc code sign
echo "[3/4] Подписание бандла (ad-hoc)..."
codesign --force --deep --sign - "$BUNDLE_DIR"

echo "=== Бандл собран в: ${BUNDLE_DIR} ==="

# 4. Attempt copy to /Applications
if cp -R "$BUNDLE_DIR" "/Applications/${APP_NAME}.app" 2>/dev/null; then
    echo "[4/4] Успешно установлено в /Applications/${APP_NAME}.app"
else
    echo "[4/4] Для установки в /Applications требуется доступ к файловой системе."
fi
