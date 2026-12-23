#!/bin/bash
# Faz o rascunho da versão com os ficheiros que o "Build Norte" já montou e testou.
# Só serve uma montagem deste repositório, que correu bem, e feita com a mesma pasta norte que está em HEAD.
# Com DRY=1 mostra o que faria e não cria nada.
set -euo pipefail
cd "$(dirname "$0")/../.."
V=$(python3 -c 'import json; print(json.load(open("norte/shared/core.json"))["version"])')
# os textos não entram na app: não contam para a comparação
same() { git diff --quiet "$1" HEAD -- norte ':!norte/CHANGELOG.md' ':!norte/README.md' 2>/dev/null; }

TAGS=$(gh api "repos/$GH_REPO/releases?per_page=100" --jq '.[].tag_name')
if grep -qx "v$V" <<<"$TAGS"; then
  echo "There is already a release or a draft for v$V."; exit 1
fi

RUN=""
while read -r id sha; do
  if same "$sha"; then RUN=$id; break; fi
done < <(gh api "repos/$GH_REPO/actions/workflows/build.yml/runs?status=success&per_page=30" \
  --jq ".workflow_runs[] | select(.head_repository.full_name == \"$GH_REPO\") | [.id, .head_sha] | @tsv")
[ -n "$RUN" ] || { echo "No finished build has the same code as main. Run Build Norte first."; exit 1; }
echo "v$V, from build $RUN"
[ -z "${DRY:-}" ] || exit 0

OUT=$(mktemp -d); mkdir "$OUT/files"
gh run download "$RUN" --dir "$OUT"
cp "$OUT/Norte for Mac/Norte-$V.dmg" "$OUT/files/"
mv "$OUT/Norte for Chrome" "$OUT/norte-extension"
(cd "$OUT" && zip -qr "files/norte-extension-$V.zip" norte-extension)
(cd "$OUT/Norte for Firefox" && zip -qr -X "$OUT/files/norte-firefox-$V.zip" .)
for d in "$OUT/norte-extension" "$OUT/Norte for Firefox"; do
  python3 -c 'import json,sys; assert json.load(open(sys.argv[1]))["version"] == sys.argv[2]' "$d/manifest.json" "$V"
done

# As notas são a parte desta versão no CHANGELOG. As ligações relativas passam a completas.
awk -v v="## v$V " 'index($0, v) == 1 { on = 1; next } on && /^## v/ { exit } on' norte/CHANGELOG.md \
  | sed "s#](\.\./#](https://github.com/$GH_REPO/blob/main/#g" > "$OUT/notes.md"
gh release create "v$V" "$OUT"/files/* --draft --target "$(git rev-parse HEAD)" --title "Norte v$V" --notes-file "$OUT/notes.md"
