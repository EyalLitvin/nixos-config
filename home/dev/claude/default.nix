{ pkgs, ... }:

# Claude Code: the package, plus everything about it this repo owns.
#
# ~/.claude is *also* Claude Code's own mutable state directory -- sessions,
# history, credentials, the plugin cache, its `synced/` directory -- so the
# whole directory is never symlinked. Only the files below are declared, and
# `recursive = true` links each one individually so that Claude's own state can
# coexist inside the same directories.
#
# What is deliberately NOT declared: the plugin cache. Marketplace plugins are
# fetched at runtime from a git remote, so `enabledPlugins` in ./settings.nix
# declares *which* are on, but their content arrives out of band -- the same
# documented boundary as the sops age key in BOOTSTRAP.md phase 4.
{
  home.packages = [ pkgs.claude-code ];

  home.file = {
    # Global instructions, loaded into every session on this machine.
    ".claude/CLAUDE.md".source = ./user-instructions.md;

    # Skills and slash commands. Available in every project, on every host.
    ".claude/skills" = { source = ./skills; recursive = true; };
    ".claude/commands" = { source = ./commands; recursive = true; };

    ".claude/settings.json".text =
      builtins.toJSON (import ./settings.nix { inherit pkgs; });
  };
}
