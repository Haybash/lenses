# Changelog

Versions follow [semantic versioning](https://semver.org). The version also lives in `.claude-plugin/plugin.json`; `tests/check.sh` checks the two match.

## 0.3.0 (2026-12-06)

- **`/write prd`:** a product requirements document template (`skills/write/templates/prd.md`): problem, users, goals, requirements grouped by capability with IDs (`WATER-01`), SHALL/MUST wording and a WHEN/THEN example each, constraints, later ideas, open questions and optional milestones. It leaves technical choices to the build's design step, and its IDs work as the source for a spec-driven build such as OpenSpec.

## 0.2.1 (2026-11-30)

Fixes from the first Linux run (Ubuntu GNOME, Wayland, Copilot CLI).

- **Tests on Linux:** `tests/check.sh` no longer uses a `tr` character set that GNU `tr` reads as a reverse range. `tests/msg_test.sh` builds its PATH from links to the basic tools it needs, so a `copilot` stand-in in `/usr/bin` (VS Code installs one) no longer stops it from running, and no real backend can be reached.
- **Msg hotkey:** on Wayland it requires `wl-clipboard` and says so, instead of falling back to `xclip`, which can't read Wayland apps' clipboard. `msg.sh --dry-run` now test-reads the clipboard, shows the backend file it would run, checks that it starts (`--version`, 10 s limit), lists other copies on PATH, and exits 1 if a check fails.
- **README:** a Linux runbook (clipboard tools, CLI install and separate CLI sign-in, the `/usr/bin/copilot` stand-in, a shortcut command with full paths), Copilot-only setup, a Copilot Chat check, what the agents are for, `/msg` in Copilot Chat vs the hotkey, voice-file lookup order, the Copilot CLI's session history, and timings stated only where measured.

## 0.2.0 (2026-11-22)

- **`/lenses <name>`:** shows one lens in detail (what it's for, how to call it, the parts of its answer, key rules, settings and what they mean, modifiers), read from the lens's own file.
- **`/lenses modifiers`:** every modifier with what it changes and an example, plus the rules for combining them. `tests/check.sh` checks it lists every modifier in `core.md`.
- **Core rules:** `core.md` now says modifiers can go anywhere in the message and several can be combined (`/research +brief +sources`). Re-run `./copilot.sh` to update Copilot's copy.
- **Tests:** six example-prompt cases for the `/lenses` views; `check.sh` also checks that the unknown-name reply lists every lens.

## 0.1.0 (2026-11-21)

First version.

- **Lenses:** Brief (the default), Research, Teach, Decide, Critique, Spar, Msg, Write, Digest and Plain, plus `/lenses` (quick reference). Shared settings, modifiers (`+brief`, `+sources`, `+simple`, `+expert`, `+table`, `+code`, `+plain`), precedence and plain-language rules in `core.md`.
- **Claude Code:** clone-and-link setup with `./link.sh` (skill links, `~/.claude/lenses`, CLAUDE.md import lines, Read permission, `--check`, `--brief on|off`), or a plugin install with a SessionStart hook.
- **Copilot:** `./copilot.sh` sets up every lens as an Agent Skill, the core rules and Brief as an instructions file, and Research, Write and Spar agents, under `~/.copilot`.
- **Msg hotkey:** `msg.sh` rewrites the clipboard in your voice from any app, on macOS and Linux, with Claude Code or the GitHub Copilot CLI.
- **Voice file:** optional, kept outside the repo in `~/.config/lenses/` (format in `skills/msg/voice.example.md`).
- **Tests:** `tests/check.sh` (file checks plus link.sh, copilot.sh and msg.sh tests) and `tests/cases.sh` (example prompts).
- **Known gaps:** the Linux checks (Copilot Chat, the hotkey, the Copilot CLI backend) haven't been run yet.
