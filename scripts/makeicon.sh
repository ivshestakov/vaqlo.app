#!/bin/bash
# Пересобирает иконку приложения: scripts/makeicon.swift рисует 1024×1024 →
# Resources/AppIcon-1024.png и Resources/AppIcon.icns. Меняете дизайн в makeicon.swift → запускаете этот скрипт.
set -euo pipefail
cd "$(dirname "$0")/.."

TMP="$(mktemp -d)"
swift scripts/makeicon.swift "$TMP/icon_1024.png" >/dev/null

mkdir "$TMP/AppIcon.iconset"
for sz in 16 32 128 256 512; do
    sips -z $sz $sz "$TMP/icon_1024.png" --out "$TMP/AppIcon.iconset/icon_${sz}x${sz}.png" >/dev/null
    d=$((sz * 2))
    sips -z $d $d "$TMP/icon_1024.png" --out "$TMP/AppIcon.iconset/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil -c icns "$TMP/AppIcon.iconset" -o Resources/AppIcon.icns
cp "$TMP/icon_1024.png" Resources/AppIcon-1024.png
rm -rf "$TMP"
echo "OK: Resources/AppIcon.icns"
