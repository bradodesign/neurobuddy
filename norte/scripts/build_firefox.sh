#!/bin/bash
# A mesma extensão, com o manifesto que o Firefox pede. Uso: bash scripts/build_firefox.sh
# Só há um código, em extension/. Aqui muda apenas o manifest.json.
set -e
cd "$(dirname "$0")/.."
sh scripts/sync.sh >/dev/null
OUT=dist/norte-firefox
rm -rf "$OUT"; mkdir -p "$OUT"
cp -R extension/. "$OUT/"
rm -f "$OUT/offscreen.html" "$OUT/offscreen.js"   # só o Chrome precisa
python3 - "$OUT/manifest.json" <<'PY'
import json, sys
p = sys.argv[1]; m = json.load(open(p))
m["permissions"] = [x for x in m["permissions"] if x not in ("tts", "offscreen")]
m["background"] = {"scripts": ["background.js"], "type": "module"}
m["options_ui"] = {"page": m.pop("options_page"), "open_in_tab": True}
m["browser_specific_settings"] = {"gecko": {"id": "norte@uxmessy.com", "strict_min_version": "142.0",
    # Nada é obrigatório. O resto só é pedido quando a pessoa carrega em Send.
    "data_collection_permissions": {"required": ["none"], "optional": ["technicalAndInteraction", "personallyIdentifyingInfo"]}}}
json.dump(m, open(p, "w"), indent=2, ensure_ascii=False)
PY
V="$(python3 -c "import json;print(json.load(open('$OUT/manifest.json'))['version'])")"
rm -f "dist/norte-firefox-$V.zip"
(cd "$OUT" && zip -qr "../norte-firefox-$V.zip" .)
echo "$PWD/dist/norte-firefox-$V.zip"
