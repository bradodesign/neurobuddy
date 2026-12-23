#!/bin/sh
# Copia shared/core.json (limiares + frases) para a extensão e para a app Mac.
# Corre sempre que mudares o core.json:  sh scripts/sync.sh
set -e
cd "$(dirname "$0")/.."
python3 -c "import json,sys; json.load(open('shared/core.json'))" || { echo "core.json inválido"; exit 1; }
{ printf '// GERADO por scripts/sync.sh a partir de shared/core.json. Não editar à mão.\nexport default '; cat shared/core.json; printf ';\n'; } > extension/core.js
mkdir -p mac-app/Sources/Norte/Resources
cp shared/core.json mac-app/Sources/Norte/Resources/core.json
# A senhora da bússola, para o aviso da app Mac: a mesma imagem da extensão.
mkdir -p mac-app/Sources/Norte/Resources/icons
cp extension/woman-light.webp extension/woman-dark.webp mac-app/Sources/Norte/Resources/icons/
# Vozes: shared/voice (gerado por scripts/gen_voices.py). Sem vozes, fica um manifesto vazio
# e as apps usam a voz do sistema.
for dest in extension/voice mac-app/Sources/Norte/Resources/voice; do
  mkdir -p "$dest"
  if [ -f shared/voice/manifest.json ]; then
    cp -R shared/voice/. "$dest/"
  elif [ ! -f "$dest/manifest.json" ]; then
    printf '{"kinds":{}}\n' > "$dest/manifest.json"
  fi
done

echo "ok: extension/core.js e mac-app/Sources/Norte/Resources/core.json atualizados (+ vozes)"
