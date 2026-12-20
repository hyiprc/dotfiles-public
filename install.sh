#!/bin/sh
# link this repo into your home: vimrc + (later) rc fragment. idempotent.
set -e
D=$(cd "$(dirname "$0")" && pwd)
if [ -e ~/.vimrc ] && [ ! -L ~/.vimrc ]; then cp -a ~/.vimrc ~/.vimrc.pre-dotfiles.$(date +%s); fi
printf "set runtimepath^=%s/vim\nsource %s/vimrc\n" "$D" "$D" > ~/.vimrc
for rc in ~/.bashrc ~/.zshrc; do
  [ -f "$rc" ] || continue
  grep -qF "dotfiles-public/bash/rc.sh" "$rc" || printf '\n[ -f %s/bash/rc.sh ] && . %s/bash/rc.sh\n' "$D" "$D" >> "$rc"
done
echo "installed: ~/.vimrc -> $D/vimrc, rc source line added"
