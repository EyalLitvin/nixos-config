{ config, lib, pkgs, ... }:

let
  # Shared with home/dev/repos/default.nix, which cannot see this config.
  secretPaths = import ./paths.nix;

  # Everything under secrets/ is a sops *binary* blob, named after the secret it
  # holds. Declaring them as a set rather than one at a time makes that
  # convention the rule: the file secrets/<name> is the secret <name>, decrypted
  # to secretPath <name>.
  binarySecrets = lib.genAttrs [
    # Android release signing, one keystore and one password per app. The same
    # key must sign every release of an app forever: a new key makes Android
    # treat the next APK as a different app and refuse to update over it, so
    # losing one of these is unrecoverable for every install already out there.
    # Mosaic's pair is also held as GitHub Actions secrets so its CI can sign;
    # shiron has no CI, so these are the only copies outside the password
    # manager. What they buy locally is a release build that signs.
    "mosaic_release_keystore"
    "mosaic_keystore_password"
    "shiron_release_keystore"
    "shiron_keystore_password"
    # Book Smarts has no CI either, so as with shiron these are the only copies
    # outside the password manager.
    "book_smarts_release_keystore"
    "book_smarts_keystore_password"
    # Formwork, as mosaic: its CI signs too, so these are also held as GitHub
    # Actions secrets on the repository. PKCS12, RSA 4096, alias `formwork`,
    # valid to 2054, SHA256 fingerprint begins 85:66:44:94.
    "formwork_release_keystore"
    "formwork_keystore_password"

    # OpenRouter API key for shiron's tools/scan_bench.py.
    "shiron_openrouter_key"
  ] (name: {
    sopsFile = ../../secrets + "/${name}";
    format   = "binary";
    path     = secretPaths.secretPath name;
  });
in
{
  # If the home directory moves, the literal in ./paths.nix -- and so every dev
  # shell that points at a secret -- goes stale silently. Fail the build instead.
  assertions = [{
    assertion = config.home.homeDirectory == secretPaths.homeDirectory;
    message = "home/secrets/paths.nix hardcodes ${secretPaths.homeDirectory}"
      + " but home.homeDirectory is ${config.home.homeDirectory}";
  }];

  # The CLI that maintains secrets/. Lives here rather than in home/cli because
  # it is this module's tool: `sops secrets/<name>` to edit one in place,
  # `sops updatekeys` after changing a recipient in .sops.yaml.
  home.packages = [ pkgs.sops ];

  sops = {
    # The one piece of this machine that cannot be declarative: the age private
    # key is what decrypts everything below, so it has to be placed by hand on a
    # new machine before home-manager can activate. See BOOTSTRAP.md phase 4.
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

    # .sops.yaml encrypts anything matching `secrets/.*` to the single personal
    # age key, which is why one committed file works on every host. Decryption
    # happens at activation time on the live machine: the encrypted file goes
    # into the Nix store, the plaintext never does.
    secrets = binarySecrets // {
      ssh_key = {
        sopsFile = ../../secrets/ssh_key;
        format = "binary";
        # OpenSSH insists on this location, so this one does not use
        # secretPath. Everything above lands under ~/.config/sops-nix/secrets/.
        path = "${config.home.homeDirectory}/.ssh/id_ed25519";
        mode = "0600";
      };
    };
  };
}
