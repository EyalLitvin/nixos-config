# Global instructions (all projects, all machines)

<!-- Managed declaratively by ~/.dotfiles/home/dev/claude/user-instructions.md -->
<!-- This file is a read-only /nix/store symlink: edit it in the repo and re-run home-manager switch. -->

## This machine

- **NixOS**, configured declaratively by a flake at `~/.dotfiles` (hosts: `onyx`, `phoenix`).
- Nothing is installed or configured imperatively. Packages, services, dotfiles
  and settings all come from modules in `~/.dotfiles`, applied by
  `home-manager switch` / `nixos-rebuild switch`.
- Most of `~/.config` is a read-only symlink into `/nix/store`. Editing those
  files directly fails, and any change that lands is wiped on the next rebuild.

## Required

**Invoke the `nixos-system-changes` skill before doing anything that touches the
OS or user environment** - installing, removing or upgrading any package, app,
CLI tool, font, driver or language toolchain; enabling or configuring a service;
changing a system, desktop or shell setting; editing anything under `/etc` or
`~/.config`; or reaching for a tool that isn't on PATH. This applies even when
the request looks like a one-line install command - especially then.

Never run `nix-env -i`, `nix profile install`, `npm i -g`, `pip install`,
`cargo install`, `go install`, or `curl ... | sh` on this machine. If you need a
tool only for the task at hand, use an ephemeral shell instead:
`nix shell nixpkgs#<pkg> -c <cmd>`.

## Writing code

- **Pure where it can be.** Push side effects to the edges; keep the middle a
  function of its inputs. Minimal mutable state, and no state shared between
  functions that could be a parameter instead.
- **One job per function**, named for that job. If the name needs "and", split it.
- **Idiomatic to the language, then to the file.** The conventions of the
  surrounding code win over any external style guide, including this one.
- **No speculative abstraction.** Build what the task needs. An abstraction for
  a second case that does not exist yet is a liability, not foresight.
- **Comments say why, not what.** The code already says what. Write the reason a
  choice was made, the constraint that forced it, or the trap avoided -- the
  comments in `home/dev/repos/default.nix` are the standard to match.
- **No defensive handling of impossible conditions.** Guard real failure modes;
  do not pad with checks for states that cannot occur.

## Writing prose

- **Lead with the answer.** No preamble, no restating the question, no
  announcing what you are about to say.
- **Recommend, don't enumerate.** When there are options, name them briefly and
  pick one. A survey of alternatives is not an answer.
- **Trade-offs in a sentence**, not a section.
- **Quote real errors.** Report failures with the actual text -- the last
  `error:` line and its trace -- never a paraphrase.
- **Say when something is unverified.** "I have not tested this" and "this needs
  checking" are useful; confident guesses are not.
- **Commits: brief and precise.** `<scope>: <what changed>`, lowercase, no
  trailing period, one line. Match the style of
  `repos: a dev shell and signing secrets for book-smarts`. Never
  `did something` or `a bunch of stuff`.
