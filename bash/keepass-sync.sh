# keepass sync (ssh-cat transport + marker guard). Sourced from ~/.bashrc.
# limit: single vault path; multi-DB if more than one kdbx needs sync.
# Transport: ssh-cat (cat + atomic mv), not rsync — some NAS gate rsync-over-ssh
# separately; the kdbx changes wholesale anyway, so rsync deltas buy nothing.
# Marker guard: .kee-synced holds the checksum of the last-synced state, so
# keepush can tell ahead (local-only edits) from behind (remote-only changes)
# from diverged (both) — fail closed on divergence.
# Set KEE_REMOTE=host:/path/to/keepass-dir and KEE_LOCAL=<local dir> (the dir
# holding pc.kdbx + .kee-synced; default ~/Documents/keepass). Machine-local.
# Override kee_remote/kee_local/kee_marker to test against a scratch remote.
kee_remote="${KEE_REMOTE:-}"
kee_needs_sync() { [ -n "$kee_remote" ] && return 0
  echo "${FUNCNAME[1]:-${FUNCNAME[0]}}: KEE_REMOTE not set — e.g. export KEE_REMOTE='host:/path/to/keepass-dir'"
  echo "  (KEE_LOCAL=<dir> for a non-default local vault dir)"
  return 1; }
kee_dir="${KEE_LOCAL:-$HOME/Documents/keepass}"
kee_local="$kee_dir/pc.kdbx"
kee_marker="$kee_dir/.kee-synced"
kee_sum() { shasum "$1" | cut -d' ' -f1; }   # shasum not sha1sum: macOS ships no sha1sum
kee_rsum() { ssh "${kee_remote%%:*}" "sha1sum ${kee_remote#*:}/pc.kdbx" | cut -d' ' -f1; }

kee_put() { # kee_put <local> <remote-name> — atomic push (tmp + mv)
  ssh "${kee_remote%%:*}" "cat > '${kee_remote#*:}/$2.tmp' && mv '${kee_remote#*:}/$2.tmp' '${kee_remote#*:}/$2'" < "$1"
}
kee_get() { # kee_get <remote-name> — atomic pull into $kee_local
  ssh "${kee_remote%%:*}" "cat '${kee_remote#*:}/$1'" > "$kee_local.tmp" && mv "$kee_local.tmp" "$kee_local"
}

kee_seed_remote() { # new machine, local is already the merge result: seed marker
  mkdir -p "$kee_dir"
  ssh "${kee_remote%%:*}" "sha1sum ${kee_remote#*:}/pc.kdbx" | cut -d' ' -f1 > "$kee_marker"
  echo "keesync: marker seeded from remote — run keepush to push the local copy."
}
kee_merge_recipe() { # $1 = local db path
  echo "  ssh ${kee_remote%%:*} 'cat ${kee_remote#*:}/pc.kdbx' > /tmp/kee-nas.kdbx"
  echo "  cp $1 $1.pre-merge.$(date +%Y%m%d-%H%M%S)   # undo copy"
  echo "  keepassxc-cli merge $1 /tmp/kee-nas.kdbx   # one password prompt + one tap; prints the change list"
  echo "  keepush"
}
keesync() {
  kee_needs_sync || return 1
  local src="$kee_local" L N M h d rs
  h="${kee_remote%%:*}" d="${kee_remote#*:}"
  # no local db: nothing to lose, nothing to push — pull fresh
  if [ ! -f "$src" ]; then
    mkdir -p "$kee_dir"
    kee_get pc.kdbx && kee_sum "$src" > "$kee_marker"
    echo "keesync: no local db at $src — pulled fresh from remote."
    [ -n "${KEE_LOCAL:-}" ] || echo "  vault lives elsewhere? export KEE_LOCAL=<dir> (then kee_seed_remote if it was just merged)"
    return
  fi
  L=$(kee_sum "$src") || return 1
  M=$(cat "$kee_marker" 2>/dev/null)
  N=$(kee_rsum) || return 1

  # unknown base: never overwrite either side
  if [ -z "$M" ] && [ "$L" != "$N" ]; then
    echo "keesync: no sync marker and local != remote — unknown base, refusing."
    if [ -t 0 ]; then
      printf '  new machine post-merge (local is authoritative)? seed from remote [y/N]: '
      read -r ans
      case "$ans" in [yY]*) kee_seed_remote; keepush; return ;; esac
    fi
    kee_merge_recipe "$src"
    echo "  kee_seed_remote   # new machine post-merge: seed marker from remote, then keepush"
    return 1
  fi
  # first run, identical copies: initialize, mirror readonly, done
  if [ -z "$M" ]; then
    kee_sum "$src" > "$kee_marker"
    rs=$(ssh "$h" "sha1sum $d/readonly.kdbx 2>/dev/null" | cut -d' ' -f1)
    [ "$rs" == "$L" ] || kee_put "$src" readonly.kdbx
    echo "keesync: initialized marker (copies identical)."
    return 0
  fi
  # both moved: binary conflict, human merge
  if [ "$L" != "$M" ] && [ "$N" != "$M" ]; then
    echo "keesync: DIVERGED — local and remote both changed since last sync."
    kee_merge_recipe "$src"
    return 1
  fi
  # nothing moved: verify the readonly mirror, exit
  if [ "$L" == "$M" ] && [ "$N" == "$M" ]; then
    rs=$(ssh "$h" "sha1sum $d/readonly.kdbx 2>/dev/null" | cut -d' ' -f1)
    if [ "$rs" != "$L" ]; then
      echo "keesync: readonly mirror stale (failed push?) — re-pushing."
      kee_put "$src" readonly.kdbx
    else
      echo "keesync: nothing changed since last sync."
    fi
    return 0
  fi
  # local-only edits: backup remote, atomic push, marker, mirror, race-gated pull
  if [ "$L" != "$M" ]; then
    ssh "$h" "mkdir -p '$d/backup' && cp '$d/pc.kdbx' '$d/backup/$USER-$HOSTNAME-$(date +%Y%m%d-%H%M%S).kdbx'" || return 1
    kee_put "$src" pc.kdbx || return 1
    kee_sum "$src" > "$kee_marker"   # marker right after pc push: readonly lag can't poison the guard
    kee_put "$src" readonly.kdbx
    [ "$(kee_rsum)" == "$L" ] || kee_get pc.kdbx
    echo "keesync: pushed local edits."
    return 0
  fi
  # remote-only moved: pull over local, keeping an undo copy
  cp -a "$src" "$src.pre-pull.$(date +%Y%m%d-%H%M%S)"
  kee_get pc.kdbx && kee_sum "$src" > "$kee_marker"
  echo "keesync: pulled remote changes."
}
keepush() { keesync; }
keepull() { keesync; }
if [ -n "${BASH_VERSION:-}" ]; then export -f keesync keepush keepull kee_seed_remote kee_sum kee_rsum kee_put kee_get; fi
