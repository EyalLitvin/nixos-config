# Claude Code's settings.json, as an expression.
#
# This file is the source of truth: ~/.claude/settings.json is a read-only
# symlink into /nix/store, exactly like the rest of ~/.config on this machine.
# The consequence worth knowing: changing a setting from inside Claude Code
# (/config) will fail to write. That is the same trade already accepted for
# every other tool here -- the setting is changed in the repo and rebuilt.
{ pkgs, ... }:

let
  # Hooks are real derivations rather than loose files in ~/.claude/hooks, so
  # they get the exec bit, a pinned PATH via runtimeInputs, and a shellcheck
  # pass at build time instead of failing silently at runtime.
  mkHook = name: src: runtimeInputs:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = builtins.readFile src;
    };

  blockImperativeInstalls = mkHook "claude-block-imperative-installs"
    ./hooks/block-imperative-installs.sh
    [ pkgs.jq pkgs.gnugrep pkgs.gnused ];

  nixParseCheck = mkHook "claude-nix-parse-check"
    ./hooks/nix-parse-check.sh
    [ pkgs.jq pkgs.nix ];

  sessionContext = mkHook "claude-session-context"
    ./hooks/session-context.sh
    [ pkgs.git pkgs.coreutils pkgs.inetutils ];

  command = drv: { type = "command"; command = pkgs.lib.getExe drv; };
in
{
  model = "opus";

  # dark-ansi inherits the terminal's ANSI palette, which Stylix already sets.
  # So Claude Code follows the system theme for free -- and will keep following
  # it when the theme engine (arc 4) starts switching palettes at runtime.
  theme = "dark-ansi";
  tui = "fullscreen";

  enabledPlugins = {
    "rust-analyzer-lsp@claude-plugins-official" = true;
  };

  hooks = {
    PreToolUse = [
      { matcher = "Bash"; hooks = [ (command blockImperativeInstalls) ]; }
    ];
    PostToolUse = [
      { matcher = "Edit|Write|MultiEdit"; hooks = [ (command nixParseCheck) ]; }
    ];
    SessionStart = [
      { hooks = [ (command sessionContext) ]; }
    ];
  };
}
