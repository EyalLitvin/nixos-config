---
description: Find the real NixOS/home-manager option or package — never guess
argument-hint: "<tool or option, e.g. openrgb or services.tailscale>"
---

Resolve `$ARGUMENTS` to a real attribute. **Never guess an attribute name** —
a guessed one produces a confusing "attribute missing" error at build time.

Work in this order and report what each step found:

1. **Package name:** `nix search nixpkgs <name>`
2. **Is there a proper module?** A `programs.<tool>.*` or `services.<tool>.*`
   option beats a bare package plus a hand-written config file. Check
   `search.nixos.org/options` for NixOS and
   `home-manager-options.extranix.com` for home-manager.
3. **Confirm by evaluation** rather than by memory:
   `nix eval nixpkgs#<attr>.meta.description`
4. Say which layer it belongs to — `system/` if it needs root, `home/`
   otherwise — and which existing category folder it goes in.
5. Report the option's type, default, and example. If several options could
   plausibly be right, list them and recommend one; do not pick silently.

Do not edit any file from this command. It answers a question.
