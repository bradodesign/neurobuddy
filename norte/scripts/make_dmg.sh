#!/bin/bash
# Cria dist/Norte-<versão>.dmg com "arrastar para Aplicações". Só em macOS.
# Com NORTE_SIGN e NOTARY_KEY, NOTARY_KEY_ID e NOTARY_ISSUER, a Apple verifica o ficheiro e o aviso desaparece: ver docs/apple-signing.md.
# Sem conta Apple Developer a app leva só a assinatura local. Na 1.ª vez o macOS avisa: ver docs/install-norte.md.
set -e
# Envia à Apple, espera pela resposta e cola o comprovativo. $1 = o que se envia, $2 = onde se cola.
check_with_apple() {
  KEY=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
  OUT="$(xcrun notarytool submit "$1" "${KEY[@]}" --wait --timeout 45m --output-format json)" || { echo "$OUT" >&2; exit 1; }
  read -r ID STATUS < <(python3 -c 'import json,sys; r=json.load(sys.stdin); print(r["id"], r["status"])' <<<"$OUT")
  if [ "$STATUS" != "Accepted" ]; then
    echo "Apple did not accept Norte: $STATUS" >&2
    xcrun notarytool log "$ID" "${KEY[@]}" >&2
    exit 1
  fi
  xcrun stapler staple "$2"
}
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STAGE="$(mktemp -d)/Norte"
mkdir -p "$STAGE"
sh "$ROOT/scripts/build_app.sh" "$STAGE" >/dev/null
if [ -n "${NORTE_SIGN:-}" ]; then
  # A app leva o seu comprovativo, para abrir sem internet depois de sair do .dmg.
  ZIP="$(mktemp -d)/Norte.zip"
  ditto -c -k --keepParent "$STAGE/Norte.app" "$ZIP"
  check_with_apple "$ZIP" "$STAGE/Norte.app"
fi
ln -s /Applications "$STAGE/Applications"
VERSION="$(python3 -c "import json;print(json.load(open('$ROOT/shared/core.json'))['version'])")"
DMG="$ROOT/dist/Norte-$VERSION.dmg"
mkdir -p "$ROOT/dist"
rm -f "$DMG"
hdiutil create -volname "Norte $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -f "$ROOT/dist/signed.txt"
if [ -n "${NORTE_SIGN:-}" ]; then
  codesign --force --timestamp --sign "$NORTE_SIGN" "$DMG"
  check_with_apple "$DMG" "$DMG"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
  echo "Checked by Apple: $ID" > "$ROOT/dist/signed.txt"
fi
echo "Done: $DMG"
