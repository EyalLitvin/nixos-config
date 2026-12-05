{ ... }:

{
  programs.gh = {
    enable = true;

    settings = {
      # Use SSH for anything gh clones or creates a remote for, matching the
      # SSH-based setup in ../ssh. Without this gh defaults to HTTPS and would
      # hand new clones a remote that needs a different auth path than every
      # existing one. (The pre-Nix config.yml this module replaced was on the
      # HTTPS default.)
      git_protocol = "ssh";

      # gh's own stock alias, carried over from that same pre-Nix config so
      # taking the file over declaratively doesn't quietly remove it.
      aliases.co = "pr checkout";
    };
  };

  # Note: programs.gh.gitCredentialHelper.enable defaults to true, which
  # registers gh as git's credential helper for github.com over HTTPS. That is
  # inert while remotes are SSH, and is what makes an occasional HTTPS clone
  # work without a PAT, so it is left at the default.

  # Authentication is deliberately NOT declared here. `gh auth login` writes
  # ~/.config/gh/hosts.yml, which this module does not manage (it owns
  # config.yml only), so a login survives a rebuild rather than being clobbered
  # by one.
  #
  # It stays imperative because it is user state rather than configuration --
  # the same distinction home/dev/repos/default.nix draws about the Android AVD
  # directory, which is created on demand rather than declared. The declarative
  # alternative is a PAT in sops exported as GH_TOKEN, and it is worse here on
  # two counts: a token broad enough to write repository Actions secrets would
  # be the most dangerous credential on this machine, sitting decrypted in
  # tmpfs for every shell, whereas gh's own OAuth token is scoped by gh and
  # revocable per device from the GitHub UI; and exporting GH_TOKEN globally
  # disables the `gh auth` subcommands that would manage it.
  #
  # So: on a new machine, `gh auth login` is a manual bootstrap step, like
  # placing the age key. Nothing in the repo depends on gh being authenticated.
}
