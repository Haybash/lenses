# Changelog

Versions follow [semantic versioning](https://semver.org). The version also lives in `.claude-plugin/plugin.json`; `tests/check.sh` checks the two match.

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
