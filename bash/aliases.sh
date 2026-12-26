# public shell config: generic aliases, functions, guarded env bootstrap.
# Sourced from ~/.bashrc (install.sh appends the line). Rule: no host aliases,
# personal paths, institution names, or credentials in this file — those live
# in the private repo (or ~/.bashrc.secrets, chmod 600, never in git).

alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
# alert: notify when a long command finishes. usage: sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

alias ta="tmux attach -t"
alias tn="tmux new -s"
alias ssh-keygen="ssh-keygen -t ecdsa -b 384 -f ./id_ecdsa_p384"

# git
alias gb="git branch -vva"
alias gl="git log --oneline --all --decorate --graph --date=short --pretty=format:'%C(178)%h %C(88)%ad %C(27)%G? %C(64)%aN  %C(auto)%d %n  %C(255)%<(72,trunc)%s' -10"
alias gn="git show --format=fuller --name-status --show-signature"
alias gnn="gl -p -1"
alias gs="git status -b --show-stash -s -uno"
alias gdd="git difftool --tool=vimdiff --no-prompt --trust-exit-code"
alias gm="git diff --name-only --diff-filter=U"
alias gmm="git mergetool --tool=diffconflicts --no-prompt"
alias gsync="git remote update -p; git merge --ff-only @{u}"

# python tooling: bare names expect the tool on PATH; machine-specific env
# paths re-alias these in the private fragment (source order: public first).
alias python="python3"
alias black="black -S -l 79"
alias isort="isort -l 79 -m 3 --tc --fgw 0 --up -n --profile black"
alias flake8="flake8 --max-line-length 79 --select B,C,E,F,W,T4 --extend-ignore E203,E501,W503,E266,E402 --max-complexity 18"

export EDITOR="vim"
export PI_BLACKHOLE_STATUSBAR='off'
export GPG_TTY=$(tty)
export PATH="$HOME/bin:$PATH"

# guarded env bootstrap: each block is a no-op where the tool isn't installed
if [ -d /usr/local/go/bin ]; then
  export GOROOT=/usr/local/go
  export GOPATH=$HOME/go
  export PATH=$PATH:/usr/local/go/bin
fi
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
[ -f "$HOME/.deno/env" ] && . "$HOME/.deno/env"
[ -f "$HOME/.local/share/bash-completion/completions/deno.bash" ] && . "$HOME/.local/share/bash-completion/completions/deno.bash"
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"   # uv
if [ -d /usr/local/cuda-12.9 ]; then
  export CUDAToolkit_ROOT="/usr/local/cuda-12.9"
  export PATH="$CUDAToolkit_ROOT/bin:$PATH"
  export LD_LIBRARY_PATH="$CUDAToolkit_ROOT/lib64:$LD_LIBRARY_PATH"
  export CUDAToolkit_INCLUDE_DIR="$CUDAToolkit_ROOT/include"
fi

# media helpers (ffmpeg)
function mp3 {
  # mp3 video.mp4
  ffmpeg -vn -sn -dn -i "$*" -codec:a libmp3lame -qscale:a 0 "${*%.*}.mp3"
  echo "${*%.*}.mp3"
}
function mp3_noquiet {
  ffmpeg -vn -sn -dn -i "$*" -codec:a libmp3lame -qscale:a 0 -af silenceremove=1:0:-50dB "${*%.*}.mp3"
  echo "${*%.*}.mp3"
}
function transcript {
  # WHISPER overridable; default expects whisper on PATH
  ${WHISPER:-whisper} "$*" --language en --model turbo -f tsv
}
function mp4trim {
  # mp4trim video.mp4 00:00:00 01:00:00
  ext="${1##*.}"
  ffmpeg -ss $2 -to $3 -i "$1" -c copy "${1%.*}_cut.$ext"
}
function makegif {
  ffmpeg -y -i $1 -vf fps=30,scale=320:-1:flags=lanczos,palettegen palette.png
  ffmpeg -y -i $1 -i palette.png -filter_complex "fps=30,scale=320:-1:flags=lanczos[x];[x][1:v]paletteuse" $1.gif
}
