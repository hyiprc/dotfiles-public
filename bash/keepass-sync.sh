# keepass sync (ssh-cat transport + marker guard). Sourced from ~/.bashrc.
# limit: single vault path; multi-DB if more than one kdbx needs sync.
# Transport: ssh-cat (cat + atomic mv), not rsync — some NAS gate rsync-over-ssh
# separately; the kdbx changes wholesale anyway, so rsync deltas buy nothing.
# Marker guard: .kee-synced holds the checksum of the last-synced state, so
# keepush can tell ahead (local-only edits) from behind (remote-only changes)
# from diverged (both) — fail closed on divergence.
# Set KEE_SYNC=host:/path/to/keepass-dir (machine-local, private fragment).
# Override kee_sync/kee_local/kee_marker to test against a scratch remote.
kee_sync="${KEE_SYNC:-}"
kee_needs_sync() { [ -n "$kee_sync" ] && return 0
  echo "${FUNCNAME[1]:-${FUNCNAME[0]}}: KEE_SYNC not set — e.g. export KEE_SYNC='host:/path/to/keepass-dir'"
  return 1; }
kee_local="$HOME/Documents/keepass/pc.kdbx"
kee_marker="$HOME/Documents/keepass/.kee-synced"
kee_sum() { sha1sum "$1" | cut -d' ' -f1; }
kee_rsum() { ssh "${kee_sync%%:*}" "sha1sum ${kee_sync#*:}/pc.kdbx" | cut -d' ' -f1; }

kee_put() { # kee_put <local> <remote-name> — atomic push (tmp + mv)
  ssh "${kee_sync%%:*}" "cat > '${kee_sync#*:}/$2.tmp' && mv '${kee_sync#*:}/$2.tmp' '${kee_sync#*:}/$2'" < "$1"
}
kee_get() { # kee_get <remote-name> — atomic pull into $kee_local
  ssh "${kee_sync%%:*}" "cat '${kee_sync#*:}/$1'" > "$kee_local.tmp" && mv "$kee_local.tmp" "$kee_local"
}

kee_merge_recipe() { # $1 = local db path
  echo "  ssh ${kee_sync%%:*} 'cat ${kee_sync#*:}/pc.kdbx' > /tmp/kee-nas.kdbx"
  echo "  cp $1 $1.pre-merge.$(date +%Y%m%d-%H%M%S)   # undo copy"
  echo "  keepassxc-cli merge $1 /tmp/kee-nas.kdbx   # one password prompt + one tap; prints the change list"
  echo "  keepush"
}
keepull() {
  kee_needs_sync || return 1
  if [ ! -f "$kee_local" ]; then
    kee_get pc.kdbx && kee_sum "$kee_local" > "$kee_marker"
    return
  fi
  local L N M
  L=$(kee_sum "$kee_local") || return 1
  M=$(cat "$kee_marker" 2>/dev/null)
  N=$(kee_rsum) || return 1
  # never pull over unsynced local edits: they would vanish into a .pre-pull copy
  # and the marker would then claim a synced state that lacks them
  if [ -n "$M" ] && [ "$L" != "$M" ]; then
    if [ "$N" != "$M" ]; then
      echo "keepull: DIVERGED — local edits unsynced and remote moved. Not pulling."
      kee_merge_recipe "$kee_local"
    else
      echo "keepull: local has unsynced edits (remote unchanged) — pushing instead of pulling."
      keepush
      return
    fi
    return 1
  fi
  if [ -z "$M" ] && [ "$L" != "$N" ]; then
    echo "keepull: no sync marker and local != remote — unknown base, refusing to pull over local."
    kee_merge_recipe "$kee_local"
    return 1
  fi
  # local undo before overwrite: edits survive a mistaken pull
  [ -f "$kee_local" ] && cp -a "$kee_local" "$kee_local.pre-pull.$(date +%Y%m%d-%H%M%S)"
  kee_get pc.kdbx && kee_sum "$kee_local" > "$kee_marker"
}

keepush() {
  kee_needs_sync || return 1
  local src="$kee_local" L N M
  [ -f "$src" ] || { echo "keepush: local db missing at $src — nothing to push."; return 1; }
  L=$(kee_sum "$src") || return 1
  M=$(cat "$kee_marker" 2>/dev/null)
  N=$(kee_rsum) || return 1

  local had=0; [ -n "$M" ] && had=1
  if [ -z "$M" ]; then
    # first run: identical copies -> initialize; different -> unknown base, treat as diverged
    if [ "$L" == "$N" ]; then kee_sum "$src" > "$kee_marker"; M="$L"
    else
      echo "keepush: no sync marker and local != remote — unknown base, refusing to push."
      echo "  back up both copies, merge locally (keepassxc-cli merge ...), then keepush"
      return 1
    fi
  fi
  # both moved since last sync: diverged — never overwrite, merge instead
  # (checked BEFORE the pull below: a pull would absorb remote and mask it)
  if [ "$L" != "$M" ] && [ "$N" != "$M" ]; then
    echo "keepush: DIVERGED — local and remote both changed since last sync. Not pushing."
    kee_merge_recipe "$src"
    return 1
  fi
  # nothing changed on either side: skip backup+push entirely
  if [ "$had" == 1 ] && [ "$L" == "$M" ] && [ "$N" == "$M" ]; then
    local rs; rs=$(ssh "${kee_sync%%:*}" "sha1sum ${kee_sync#*:}/readonly.kdbx 2>/dev/null" | cut -d' ' -f1)
    if [ "$rs" != "$L" ]; then
      echo "keepush: readonly mirror stale (failed push?) — re-pushing."
      kee_put "$src" readonly.kdbx
      return 0
    fi
    echo "keepush: nothing changed since last sync."
    return 0
  fi
  # remote moved, local didn't: nothing to lose, pull then push
  if [ "$N" != "$M" ] && [ "$L" == "$M" ]; then
    kee_get pc.kdbx || return 1
    L=$(kee_sum "$src")
  fi
  # local-only edits (or no change): safe to push — remote backup, then atomic replace
  local h="${kee_sync%%:*}" d="${kee_sync#*:}"
  ssh "$h" "mkdir -p '$d/backup' && cp '$d/pc.kdbx' '$d/backup/$USER-$HOSTNAME-$(date +%Y%m%d-%H%M%S).kdbx'" || return 1
  kee_put "$src" pc.kdbx || return 1
  kee_sum "$src" > "$kee_marker"   # marker right after pc push: readonly lag can't poison the guard
  kee_put "$src" readonly.kdbx
  # auto-pull only if remote moved during the push: checksum gate, not a blind 1.4 MB cat
  [ "$(kee_rsum)" == "$L" ] || kee_get pc.kdbx
}
export -f keepush keepull kee_sum kee_rsum kee_put kee_get
