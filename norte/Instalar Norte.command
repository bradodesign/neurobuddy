#!/bin/bash
# Instalador do Norte (macOS 13+, Apple Silicon ou Intel).
# Duplo clique neste ficheiro. Se o macOS bloquear: botão direito → Abrir.
#
# O que faz:
#   1. Põe o Norte em ~/Documents/norte (guarda a versão anterior ao lado, se existir)
#   2. Compila a app de barra de menu e instala-a em ~/Applications/Norte.app
#   3. Abre a app e prepara a extensão do Chrome (o último passo é teu: 3 cliques)
#   4. Opcional: abrir o Norte ao ligar o Mac
set -e
clear
B="\033[1m"; D="\033[2m"; G="\033[32m"; R="\033[31m"; N="\033[0m"
step() { printf "\n${B}%s${N}\n" "$1"; }
ok()   { printf "${G}✓${N} %s\n" "$1"; }
fail() { printf "${R}✗ %s${N}\n" "$1"; printf "\nPrime Enter para fechar."; read -r _; exit 1; }

SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Documents/norte"
APP="$HOME/Applications/Norte.app"

printf "${B}Norte${N} ${D}· um projeto UX Messy${N}\n"
printf "${D}Tudo fica neste Mac. Nada é enviado para lado nenhum.${N}\n"

# 1. Pasta
step "1/4  Pasta do Norte"
if [ "$SRC" != "$DEST" ]; then
  if [ -d "$DEST" ]; then
    OLD="$DEST-anterior-$(date +%Y%m%d-%H%M%S)"
    mv "$DEST" "$OLD"
    ok "versão anterior guardada em $(basename "$OLD")"
  fi
  mkdir -p "$DEST"
  cp -R "$SRC/." "$DEST/"
fi
cd "$DEST"
chmod -R u+w "$DEST" 2>/dev/null || true   # ficheiros copiados podem vir só de leitura
sh scripts/sync.sh >/dev/null
ok "código em ~/Documents/norte"

# 2. Compilar e instalar
step "2/4  App Norte"
if ! xcode-select -p >/dev/null 2>&1; then
  printf "Falta instalar as ferramentas de linha de comandos da Apple (grátis, ~10 min).\n"
  printf "Vai abrir a janela da Apple. Quando acabar, faz duplo clique neste ficheiro outra vez.\n"
  xcode-select --install || true
  fail "Ferramentas da Apple em falta"
fi
printf "${D}a compilar (a primeira vez demora 1 a 3 minutos)…${N}\n"
pkill -x Norte 2>/dev/null || true
mkdir -p "$HOME/Applications"
sh "$DEST/scripts/build_app.sh" "$HOME/Applications" >/dev/null || fail "A compilação falhou. Manda ao Claude o ficheiro mac-app/build.log."
open "$APP"
ok "Norte.app instalada em ~/Applications e aberta (canto inferior direito + ícone na barra de menu)"
printf "${D}Atalho: ⌥⌘N mostra/esconde. Se pediu acesso de Acessibilidade, liga o Norte na lista.${N}\n"
printf "${D}Depois de cada atualização, o macOS pode pedir para voltares a ligar essa permissão.${N}\n"

# 3. Extensão do Chrome (opcional)
step "3/4  Extensão do Chrome (opcional)"
printf "A app do Mac já faz tudo sozinha. Queres também a extensão do Chrome? [s/N] "; read -r ext
if [ "$ext" = "s" ] || [ "$ext" = "S" ]; then
  osascript -e 'tell application "Google Chrome" to open location "chrome://extensions/"' >/dev/null 2>&1 || open -a "Google Chrome" || true
  open -R "$DEST/extension/manifest.json"
  printf "No Chrome: liga ${B}Modo de programador${N} → ${B}Carregar sem compactação${N} → pasta ${B}extension${N}.\n"
else
  ok "sem extensão"
fi

# 4. Arranque automático
step "4/4  Abrir o Norte quando ligas o Mac?"
printf "[s/N] "; read -r yn
if [ "$yn" = "s" ] || [ "$yn" = "S" ]; then
  osascript -e "tell application \"System Events\" to make login item at end with properties {path:\"$APP\", hidden:true}" >/dev/null 2>&1 \
    && ok "vai abrir sozinho ao ligar o Mac" \
    || printf "Não consegui. Faz em Definições do Sistema → Geral → Itens de início de sessão.\n"
fi

printf "\n${G}${B}Pronto.${N}\n"
printf "${D}Vozes gravadas: vê a secção \"Vozes\" no README. Sem elas, o Norte usa a voz do sistema.${N}\n"
printf "\nPrime Enter para fechar."
read -r _
