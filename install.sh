#!/usr/bin/env bash
# public dotfiles installer: vim config for a new machine. Idempotent, safe to re-run.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
rc="$HOME/.bashrc"; case "$SHELL" in */zsh) rc="$HOME/.zshrc";; esac
case "$(uname)" in Darwin) rc="$HOME/.bash_profile";; esac

# msg library (console-style skill): TTY = dynamic in-flight line erased by the
# next msg_*; results/warnings persistent. Non-TTY: plain lines, no escapes.
GN=$'\e[32m'; YW=$'\e[33m'; RD=$'\e[31m'; CL=$'\e[0m'
msg_info()  { if [ -t 1 ]; then printf '\r\033[K%s… %s' "$YW" "$1"; else printf '… %s\n' "$1"; fi; }
msg_ok()    { if [ -t 1 ]; then printf '\r\033[K%s✔ %s%s\n' "$GN" "$1" "$CL"; else printf '✔ %s\n' "$1"; fi; }
msg_warn()  { if [ -t 1 ]; then printf '\r\033[K%sℹ %s%s\n' "$YW" "$1" "$CL"; else printf 'ℹ %s\n' "$1"; fi; }
msg_error() { if [ -t 1 ]; then printf '\r\033[K%s✘ %s%s\n' "$RD" "$1" "$CL" >&2; else printf '✘ %s\n' "$1" >&2; fi; }

if [ "$(id -u)" -eq 0 ]; then
  msg_error "run as a normal user, not root"
  exit 1
fi

if grep -qs 'dotfiles-public/vimrc' "$HOME/.vimrc" 2>/dev/null; then
  msg_warn "~/.vimrc already sources this repo — nothing to do"
else
  msg_info "installing vimrc source line"
  cp "$HOME/.vimrc" "$HOME/.vimrc.pre-install" 2>/dev/null || true
  printf 'source %s/vimrc\n' "$repo" >> "$HOME/.vimrc"
  msg_ok "appended vimrc source line to ~/.vimrc"
fi

if grep -qs "runtimepath^=$repo/vim" "$HOME/.vimrc" 2>/dev/null; then
  msg_warn "runtimepath already set — nothing to do"
else
  msg_info "adding vim/ to runtimepath"
  printf 'set runtimepath^=%s/vim\n' "$repo" >> "$HOME/.vimrc"
  msg_ok "added vim/ to runtimepath (colorscheme)"
fi

for frag in bash/aliases.sh bash/keepass-sync.sh; do
  if grep -qs "dotfiles-public/$frag" "$rc" 2>/dev/null; then
    msg_warn "$frag already sourced — nothing to do"
  else
    msg_info "appending $frag source line to ~/.bashrc"
    printf '. "$HOME/dotfiles-public/%s"\n' "$frag" >> "$rc"
    msg_ok "appended $frag"
  fi
done

msg_ok "done: dotfiles installed from $repo"
printf 'next: open vim — :colorscheme grb256 to verify\n'
