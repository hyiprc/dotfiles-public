# dotfiles-public — shareable editor/shell config

`vimrc` — the author's vim config (utf-8, 79-col wrap, list formatting, indent
folding). The grb256 colorscheme is optional (`silent!`).

`bash/keepass-sync.sh` — one `keesync` core (ssh-cat transport + `.kee-synced` marker guard,
fail-closed on divergence); `keepush`/`keepull` are thin wrappers so old muscle memory works.
Needs `KEE_REMOTE=host:/path` (and `KEE_LOCAL=<dir>` for a non-default
local vault dir) set machine-local.

`bash/aliases.sh` — generic shell aliases (ls, git, tmux, python style tools),
guarded env bootstrap (go/nvm/deno/uv/cuda skipped where absent), and ffmpeg
media helpers. No hosts, personal paths, or credentials.

Install: `git clone … && ./install.sh` — points `~/.vimrc` at this repo, adds
`vim/` to runtimepath, and appends one source line to `~/.bashrc` (existing
`~/.vimrc` backed up first). Idempotent: re-runs report what they skipped.

Machine-specific config (hosts, sync paths, keys) lives in a separate private
repo and is deliberately not here.
