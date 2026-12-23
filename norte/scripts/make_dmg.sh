#!/bin/bash
# Cria dist/Norte-<versão>.dmg com "arrastar para Aplicações". Só em macOS.
# Com NORTE_SIGN e NOTARY_KEY, NOTARY_KEY_ID e NOTARY_ISSUER, a Apple verifica o ficheiro e o aviso desaparece: ver docs/apple-signing.md.
# Sem conta Apple Developer a app leva só a assinatura local. Na 1.ª vez o macOS avisa: ver docs/install-norte.md.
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
rm -f "$ROOT/dist/signed.txt"
if [ -n "${NORTE_SIGN:-}" ]; then
  codesign --force --timestamp --sign "$NORTE_SIGN" "$DMG"
  KEY=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
  OUT="$(xcrun notarytool submit "$DMG" "${KEY[@]}" --wait --timeout 45m --output-format json)" || { echo "$OUT" >&2; exit 1; }
  read -r ID STATUS < <(python3 -c 'import json,sys; r=json.load(sys.stdin); print(r["id"], r["status"])' <<<"$OUT")
  if [ "$STATUS" != "Accepted" ]; then
    echo "Apple did not accept Norte: $STATUS" >&2
    xcrun notarytool log "$ID" "${KEY[@]}" >&2
    exit 1
  fi
  xcrun stapler staple "$DMG"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
  echo "Checked by Apple: $ID" > "$ROOT/dist/signed.txt"
fi
echo "Done: $DMG"
