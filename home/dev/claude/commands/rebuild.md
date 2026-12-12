---
description: Build, show the diff, ask, then switch — never switch unasked
argument-hint: "[home|system|both]  (default: both)"
---

Apply this repo to this machine, in the order section 4 of the
`nixos-system-changes` skill prescribes: **build before switching, and ask
before switching.**

1. `cd ~/.dotfiles` and confirm the host with `hostname`.
2. Build only — this activates nothing:
   - home: `home-manager build --flake .#eyal@$(hostname)`
   - system: `nixos-rebuild build --flake .#$(hostname)`
3. If a build fails, stop and report the actual error text. Quote the last
   `error:` line and its trace rather than paraphrasing it.
4. If it succeeds, show what would change before asking — `nvd diff` between
   the current generation and `./result` if available, otherwise summarise.
5. **Ask before switching.** Switching mutates the live machine and
   `nixos-rebuild` needs sudo.
6. On approval: `home-manager switch --flake .#eyal@$(hostname)` and/or
   `sudo nixos-rebuild switch --flake .#$(hostname)`.
7. Report what changed. If the switch failed, give the rollback command from
   section 4 of the skill rather than guessing at a fix.

Scope: $ARGUMENTS
