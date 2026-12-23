#!/bin/bash
# Compila a app e monta Norte.app (com ícone). Uso: sh scripts/build_app.sh [pasta-destino]
# Precisa das ferramentas de linha de comandos da Apple (xcode-select --install).
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/dist}"
mkdir -p "$OUT"
cd "$ROOT"
sh scripts/sync.sh >/dev/null

cd mac-app
LOG="$ROOT/mac-app/build.log"
if ! swift build -c release >"$LOG" 2>&1; then
  grep -E "error:" "$LOG" | head -30
  echo "The build failed. Details in mac-app/build.log" >&2
  exit 1
fi
BIN="$(swift build -c release --show-bin-path)"

APP="$OUT/Norte.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/Norte" "$APP/Contents/MacOS/Norte"
# Os recursos (frases, vozes, ícones). Ver Bundle.norte em Core.swift.
cp -R "$BIN/Norte_Norte.bundle" "$APP/Contents/Resources/"
cp "$ROOT/mac-app/Packaging/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

VERSION="$(python3 -c "import json;print(json.load(open('$ROOT/shared/core.json'))['version'])" 2>/dev/null || echo 0.5.0)"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Norte</string>
  <key>CFBundleDisplayName</key><string>Norte</string>
  <key>CFBundleIdentifier</key><string>com.uxmessy.norte</string>
  <key>CFBundleExecutable</key><string>Norte</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>Norte, a UX Messy project</string>
</dict></plist>
PLIST
# Com NORTE_SIGN ("Developer ID Application: …"), a assinatura é a da conta Apple, com a proteção que a Apple exige.
# Sem isso, a assinatura é local e gratuita. Não tira o aviso da Apple, mas sem ela o macOS pode dizer que a app está
# "danificada" e não mostrar o botão Open Anyway. Tem de ser o último passo: depois nada muda lá dentro.
xattr -cr "$APP"
if [ -n "${NORTE_SIGN:-}" ]; then
  codesign --force --options runtime --timestamp --sign "$NORTE_SIGN" "$APP"
else
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"
touch "$APP"   # o Finder atualiza o ícone
echo "$APP"
