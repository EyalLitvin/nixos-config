# PostToolUse(Edit|Write|MultiEdit): parse-check edited Nix files.
#
# Without this, a syntax error surfaces minutes later as a build failure with a
# trace. nix-instantiate --parse is purely syntactic -- it does not evaluate, so
# imports and missing arguments are not errors here, only malformed syntax is.
set -euo pipefail

file=$(jq -r '.tool_input.file_path // ""')
case "$file" in
  *.nix) ;;
  *) exit 0 ;;
esac
[ -f "$file" ] || exit 0

if ! out=$(nix-instantiate --parse "$file" 2>&1 >/dev/null); then
  printf 'Nix syntax error in %s -- fix before continuing:\n\n%s\n' "$file" "$out" >&2
  exit 2
fi
exit 0
