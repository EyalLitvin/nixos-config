# PreToolUse(Bash): refuse imperative package installs.
#
# ~/.dotfiles/CLAUDE.md states this rule, but a stated rule depends on the
# model choosing to honour it. This makes it a mechanism: the call never runs.
#
# Patterns are anchored at a command position (start of line, or after a shell
# separator) so that merely *mentioning* one -- `grep "pip install" notes.md` --
# is not blocked. Exit 2 blocks the tool call and shows stderr to Claude.
set -euo pipefail

command=$(jq -r '.tool_input.command // ""')
[ -n "$command" ] || exit 0

# One command per line, so patterns can anchor to a command position.
normalised=$(printf '%s\n' "$command" | sed -E 's/(\|\||&&|;|\||\$\()/\n/g')

deny() {
  printf 'BLOCKED by hook: %s\n\n%s\n' "$1" "$2" >&2
  exit 2
}

match() { printf '%s\n' "$normalised" | grep -Eqi "^[[:space:]]*(sudo[[:space:]]+)?$1"; }

# Pipe-to-shell has to be tested against the *raw* command: the normalisation
# above splits on `|`, which would remove the very pipe being looked for.
match_raw() { printf '%s\n' "$command" | grep -Eqi "$1"; }

nix_way='Declare it in ~/.dotfiles instead and rebuild, or use an ephemeral
shell for one-off use: nix shell nixpkgs#<pkg> -c <cmd>
See the nixos-system-changes skill.'

match 'nix-env[[:space:]]+(-i|-e|-iA|--install|--uninstall)' \
  && deny "nix-env mutates an untracked user profile." "$nix_way"
match 'nix[[:space:]]+profile[[:space:]]+(install|add|remove)' \
  && deny "nix profile mutates an untracked user profile." "$nix_way"
match 'npm[[:space:]]+(i|install|add)[[:space:]]+.*(-g|--global)' \
  && deny "npm -g installs outside the Nix store." "$nix_way"
match 'yarn[[:space:]]+global[[:space:]]+add' \
  && deny "yarn global installs outside the Nix store." "$nix_way"
match 'pnpm[[:space:]]+(add|install)[[:space:]]+.*(-g|--global)' \
  && deny "pnpm -g installs outside the Nix store." "$nix_way"
match 'cargo[[:space:]]+install' \
  && deny "cargo install writes to ~/.cargo, outside the Nix store." "$nix_way"
match 'go[[:space:]]+install' \
  && deny "go install writes to GOPATH, outside the Nix store." "$nix_way"
match_raw '(curl|wget)[^|]*\|[[:space:]]*(sudo[[:space:]]+)?(sh|bash|zsh)([[:space:]]|$)' \
  && deny "curl | sh runs an unreviewed installer outside Nix." "$nix_way"
match '(apt|apt-get|dnf|yum|pacman|zypper)[[:space:]]+(install|remove)' \
  && deny "That is another distro's package manager. This is NixOS." "$nix_way"
match 'sudo[[:space:]]+systemctl[[:space:]]+(enable|disable|mask)' \
  && deny "Enabling units imperatively leaves untracked state." \
"Declare it: services.<name>.enable for system, or systemd.user.services.* /
a home-manager module for user units. systemctl --user restart, to *test*
after a rebuild, is fine."

# pip is the one rule with a legitimate exception, so it says so rather than
# just refusing: saddle-point's dev shell creates and activates a venv.
match 'pip3?[[:space:]]+install' \
  && deny "pip install into the global environment is not reproducible." \
"If this is a project dependency, it belongs in that project's dev shell --
either as a Python package in mkShell, or inside a project venv the shellHook
creates (see saddle-point in home/dev/repos/default.nix)."

exit 0
