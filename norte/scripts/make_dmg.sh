#!/bin/bash
# Cria dist/Norte-<versão>.dmg com "arrastar para Aplicações". Só em macOS.
# Nota: sem conta Apple Developer a app não vai assinada/notarizada; quem a abrir pela 1.ª vez
# tem de fazer botão direito → Abrir.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STAGE="$(mktemp -d)/Norte"
mkdir -p "$STAGE"
sh "$ROOT/scripts/build_app.sh" "$STAGE" >/dev/null
ln -s /Applications "$STAGE/Applications"
VERSION="$(python3 -c "import json;print(json.load(open('$ROOT/shared/core.json'))['version'])")"
DMG="$ROOT/dist/Norte-$VERSION.dmg"
mkdir -p "$ROOT/dist"
rm -f "$DMG"
hdiutil create -volname "Norte $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
echo "Done: $DMG"
