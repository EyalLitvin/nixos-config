# Where a decrypted secret lands on disk.
#
# This is a plain file rather than a module option because the two modules that
# need to agree on it cannot see each other's `config`:
#
#   home/secrets/default.nix   sets   sops.secrets.<name>.path
#   home/dev/repos/default.nix reads  it, to point a dev shell at the secret
#
# and the second one is *also* imported into flake-parts' `perSystem` by
# flake.nix, to build the devShells that direnv actually loads. In that context
# there is no home-manager config at all -- `config.sops` does not exist -- so
# reaching for it works under `home-manager build` and then fails the moment you
# cd into the project. Hence a literal, shared by both.
let
  # Pinned in home/default.nix. The assertion in ./default.nix fails the build
  # if these two ever drift apart.
  homeDirectory = "/home/eyal";
in
{
  inherit homeDirectory;

  # Happens to be sops-nix's own defaultSymlinkPath, but ./default.nix sets it
  # explicitly on every secret so this file is the source of truth rather than a
  # library default we'd silently inherit a change to. The target is a symlink
  # into $XDG_RUNTIME_DIR/secrets.d -- tmpfs, so nothing survives a reboot.
  secretPath = name: "${homeDirectory}/.config/sops-nix/secrets/${name}";
}
