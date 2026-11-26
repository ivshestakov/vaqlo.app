#!/bin/bash
# Тестовая сборка: dist/sra4 Dev.app — работает с той же библиотекой записей, что и sra4,
# но не мешает ему. Свой bundle id (уведомления и Launch Services её не путают с обычной),
# без агента автозапуска, без виджета Control Center и без Sparkle. Одновременно
# с обычным sra4 не запускается (SingleInstance).
#
# Подпись — стабильной личностью (по умолчанию Developer ID Application), чтобы macOS
# не спрашивала разрешения и доступ к Keychain заново после каждой сборки.
# Другая личность: VAQLO_DEV_IDENTITY="Apple Development: …" scripts/build_dev.sh
set -euo pipefail

cd "$(dirname "$0")/.."

scripts/build_app.sh

SRC="dist/sra4.app"
APP="dist/sra4 Dev.app"
rm -rf "$APP" "dist/Vaqlo Dev.app"   # старое имя: второй бандл с тем же id не оставляем
mv "$SRC" "$APP"   # бандла с обычным id в dist не остаётся

PLIST="$APP/Contents/Info.plist"
PB=/usr/libexec/PlistBuddy
VERSION="$($PB -c "Print :CFBundleShortVersionString" "$PLIST")"
$PB -c "Set :CFBundleIdentifier com.vaqlo.recorder.dev" "$PLIST"
$PB -c "Set :CFBundleName sra4 Dev" "$PLIST"
$PB -c "Set :CFBundleDisplayName sra4 Dev" "$PLIST"
$PB -c "Set :CFBundleShortVersionString $VERSION-dev" "$PLIST"
for key in SUFeedURL SUPublicEDKey SUEnableAutomaticChecks SUScheduledCheckInterval SUVerifyUpdateBeforeExtraction; do
    $PB -c "Delete :$key" "$PLIST" 2>/dev/null || true
done

rm -rf "$APP/Contents/Library" "$APP/Contents/Extensions"   # в Library был только агент автозапуска

# Права приложения без app group: общий контейнер принадлежит обычному Vaqlo и его виджету.
TMP="$(mktemp -d -t vaqlo-dev)"
trap 'rm -rf "$TMP"' EXIT
ENTITLEMENTS="$TMP/Vaqlo.entitlements"
cp Resources/Vaqlo.entitlements "$ENTITLEMENTS"
$PB -c "Delete :com.apple.security.application-groups" "$ENTITLEMENTS"  # plutil путает точки в ключе с путём

IDENTITY="${VAQLO_DEV_IDENTITY:-$(security find-identity -v -p codesigning \
    | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -1)}"
if [[ -n "$IDENTITY" ]]; then
    SIGN=(codesign --force --timestamp=none --options runtime --sign "$IDENTITY")
else
    # Ad-hoc: под hardened runtime фреймворк без команды не загрузится — без runtime.
    echo "⚠ Нет личности для подписи — ad-hoc. macOS будет заново спрашивать разрешения после каждой сборки." >&2
    SIGN=(codesign --force --sign -)
fi

# Изнутри наружу, как в release.sh.
SP="$APP/Contents/Frameworks/Sparkle.framework/Versions/B"
for xpc in "$SP/XPCServices/"*.xpc; do [[ -e "$xpc" ]] && "${SIGN[@]}" "$xpc"; done
"${SIGN[@]}" "$SP/Autoupdate"
"${SIGN[@]}" "$SP/Updater.app"
"${SIGN[@]}" "$APP/Contents/Frameworks/Sparkle.framework"
"${SIGN[@]}" "$APP/Contents/Resources/whisper-cli"
"${SIGN[@]}" "$APP/Contents/Resources/llama-completion"
"${SIGN[@]}" --entitlements "$ENTITLEMENTS" "$APP"

codesign --verify --deep --strict "$APP"
echo "OK: $(pwd)/$APP (${IDENTITY:-ad-hoc})"
