# SessionStart: state Claude would otherwise rediscover every session.
# Kept to four lines -- this lands in the context of every single session.
set -euo pipefail

printf 'Host: %s\n' "$(hostname)"

# The generation *number* lives in the profile symlink's name
# (system-123-link); /run/current-system points straight at the store path, so
# it carries the version label but not the number. Both are worth having.
sysprofile=/nix/var/nix/profiles/system
if [ -L "$sysprofile" ]; then
  gen=$(basename "$(readlink "$sysprofile")" | sed -E 's/^system-([0-9]+)-link$/\1/')
  if [ -r /run/current-system/nixos-version ]; then
    printf 'NixOS: %s (generation %s)\n' "$(cat /run/current-system/nixos-version)" "$gen"
  else
    printf 'NixOS: generation %s\n' "$gen"
  fi
fi

hm="$HOME/.local/state/nix/profiles/home-manager"
[ -L "$hm" ] || hm="/nix/var/nix/profiles/per-user/$USER/home-manager"
if [ -L "$hm" ]; then
  printf 'Home-manager: generation %s\n' \
    "$(basename "$(readlink "$hm")" | sed -E 's/^home-manager-([0-9]+)-link$/\1/')"
fi

if [ -d "$HOME/.dotfiles/.git" ]; then
  branch=$(git -C "$HOME/.dotfiles" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '?')
  dirty=$(git -C "$HOME/.dotfiles" status --porcelain 2>/dev/null | wc -l)
  if [ "$dirty" -gt 0 ]; then
    printf 'dotfiles: %s, %s uncommitted change(s)\n' "$branch" "$dirty"
  else
    printf 'dotfiles: %s, clean\n' "$branch"
  fi
fi
