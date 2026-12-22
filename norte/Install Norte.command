#!/bin/bash
# Norte installer (macOS 13+, Apple Silicon or Intel).
# Double-click this file. If macOS blocks it: right-click → Open.
#
# What it does:
#   1. Puts Norte in ~/Documents/norte (keeps any previous version next to it)
#   2. Builds the menu-bar app and installs it in ~/Applications/Norte.app
#   3. Opens the app and prepares the Chrome extension (the last step is yours: 3 clicks)
#   4. Optional: open Norte when the Mac starts
set -e
clear
B="\033[1m"; D="\033[2m"; G="\033[32m"; R="\033[31m"; N="\033[0m"
step() { printf "\n${B}%s${N}\n" "$1"; }
ok()   { printf "${G}✓${N} %s\n" "$1"; }
fail() { printf "${R}✗ %s${N}\n" "$1"; printf "\nPress Enter to close."; read -r _; exit 1; }

SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Documents/norte"
APP="$HOME/Applications/Norte.app"

printf "${B}Norte${N} ${D}· a UX Messy project${N}\n"
printf "${D}Your work stays on this Mac.${N}\n"

# 1. Folder
step "1/4  Norte folder"
if [ "$SRC" != "$DEST" ]; then
  if [ -d "$DEST" ]; then
    OLD="$DEST-anterior-$(date +%Y%m%d-%H%M%S)"
    mv "$DEST" "$OLD"
    ok "previous version kept in $(basename "$OLD")"
  fi
  mkdir -p "$DEST"
  cp -R "$SRC/." "$DEST/"
fi
cd "$DEST"
chmod -R u+w "$DEST" 2>/dev/null || true   # copied files can be read-only
sh scripts/sync.sh >/dev/null
ok "code in ~/Documents/norte"

# 2. Build and install
step "2/4  Norte app"
if ! xcode-select -p >/dev/null 2>&1; then
  printf "Apple's command line tools need to be installed (free, ~10 min).\n"
  printf "Apple's window will open. When it's done, double-click this file again.\n"
  xcode-select --install || true
  fail "Apple tools missing"
fi
printf "${D}building (the first time takes 1 to 3 minutes)…${N}\n"
pkill -x Norte 2>/dev/null || true
mkdir -p "$HOME/Applications"
if ! sh "$DEST/scripts/build_app.sh" "$HOME/Applications"; then
  cp mac-app/build.log "$SRC/build.log" 2>/dev/null || true
  grep -E "error:" mac-app/build.log 2>/dev/null | pbcopy || true
  [ -d "$APP" ] && open "$APP"   # the previous Norte keeps working
  fail "The build failed. The errors above are copied: paste them where you got this file."
fi
open "$APP"
ok "Norte.app installed in ~/Applications and open (bottom-right corner + menu bar icon)"
printf "${D}Shortcut: ⌥⌘N shows/hides. If it asked for Accessibility access, turn Norte on in the list.${N}\n"
printf "${D}After each update, macOS may ask you to turn that permission on again.${N}\n"

# 3. Chrome extension (optional)
step "3/4  Chrome extension (optional)"
printf "The Mac app already does everything. Do you also want the Chrome extension? [y/N] "; read -r ext
if [ "$ext" = "y" ] || [ "$ext" = "Y" ] || [ "$ext" = "s" ] || [ "$ext" = "S" ]; then
  osascript -e 'tell application "Google Chrome" to open location "chrome://extensions/"' >/dev/null 2>&1 || open -a "Google Chrome" || true
  open -R "$DEST/extension/manifest.json"
  printf "In Chrome: turn on ${B}Developer mode${N} → ${B}Load unpacked${N} → the ${B}extension${N} folder.\n"
else
  ok "no extension"
fi

# 4. Open at login
step "4/4  Open Norte when your Mac starts?"
printf "[y/N] "; read -r yn
if [ "$yn" = "y" ] || [ "$yn" = "Y" ] || [ "$yn" = "s" ] || [ "$yn" = "S" ]; then
  osascript -e "tell application \"System Events\" to make login item at end with properties {path:\"$APP\", hidden:true}" >/dev/null 2>&1 \
    && ok "it will open when your Mac starts" \
    || printf "Couldn't do it. Use System Settings → General → Login Items.\n"
fi

printf "\n${G}${B}Done.${N}\n"
printf "${D}Recorded voices: see the \"Voices\" section in the README. Without them, Norte uses the system voice.${N}\n"
printf "\nPress Enter to close."
read -r _
