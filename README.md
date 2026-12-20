# dotfiles-public — shareable editor/shell config

`vimrc` — the author's vim config (utf-8, 79-col wrap, list formatting, indent
folding). The grb256 colorscheme is optional (`silent!`).

Install: `git clone … && ./install.sh` — points `~/.vimrc` at this repo and
adds an rc source line (existing `~/.vimrc` backed up first).

Machine-specific config (hosts, sync paths, keys) lives in a separate private
repo and is deliberately not here.
