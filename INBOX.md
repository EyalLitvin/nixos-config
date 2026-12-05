# Inbox

When something bothers you about the system mid-week, write it here.
Periodically open a Claude session and say: "implement INBOX.md items."

---

- sometimes randomly the wifi stops working, and the machine can't find my home network
  (deferred — observe next occurrence to determine if driver crash vs. power management)
- I would like to have keyboard shortcut to lock the screen (like Win+L)
- I would like the keybinds to work even when I am on another language.
- I want to add a configurable status bar option for showing battery life, and turning it on in phoenix (it is a laptop). 
- install discord
- install github cli (gh something something)
- install discord
- maybe some kind of utility to see the git state of all dev projects. like a dashboard but cli tool for that.
- create an option to pick a specific wallpaper
- formwork needs an OpenRouter key for its content pipeline: `sops secrets/formwork_openrouter_key`,
  add the name to home/secrets/default.nix, then export OPENROUTER_KEY in its dev shell (the shiron
  entry is the pattern). Not urgent — nothing runs the pipeline yet.
- formwork's release keystore is done — generated, sops-encrypted, wired into its dev shell, 5 Dec
  2026. What is left is outside this repo: set KEYSTORE_BASE64, KEYSTORE_PASSWORD and KEY_PASSWORD as
  secrets, and KEY_ALIAS as a variable, on EyalLitvin/formwork so its CI can sign. The values are in
  ~/.local/share/formwork-signing/ on phoenix, and in sops either way. See formwork's
  docs/platform/build.md §5.
- prolix dev shells go stale silently: .envrc points at ~/.dotfiles as a *path* flake, so nix-direnv
  does not notice an edit to repos/default.nix and keeps printing "using cached dev shell" with the
  old environment. Hit this on formwork (java: command not found in a shell that builds fine). Fix is
  `rm -rf .direnv && direnv exec . true`. Worth solving properly in prolix -- maybe have the activation
  step touch .envrc, or have it drop .direnv, when a project's shell derivation changes.
