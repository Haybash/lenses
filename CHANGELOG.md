# Changelog

Versions follow [semantic versioning](https://semver.org). The version also lives in `.claude-plugin/plugin.json`; `tests/check.sh` checks the two match.

## 0.6.0 (2026-12-27)

- **`/lens-write doc design` for builder-verifier plans:** when the material says the plan is for the `builder-verifier-workflow` skill, Write reads that skill's risk checklist (`references/risk-checklist.md`, format 1) and drafts a Scope boundaries block (Out of scope, Must always hold) for each risky Rollout step, for the user to approve with the plan. Routine steps get no extra text. If the checklist is missing or in another format, it says so and leaves the blocks to be added by hand. Other documents are unchanged.
- **`/lens-write doc design bvw`:** a direct way to ask for a builder-verifier plan.
- **`/lens-write` with no type** now asks which type to write instead of guessing from the material: Doc, Report, Slides, or Proposal or PRD, then the doc kind (including the builder-verifier design doc). It uses the app's choice tool where there is one, otherwise a numbered list.

## 0.5.1 (2026-12-19)

- **`/lens-write doc design`:** the Rollout section is now a table (Step, Delivers, AC, Depends on, Done when), so it can be used directly as a milestone list. How it's tested and how it's undone stay as two short lines under the table. Other templates are unchanged.

## 0.5.0 (2026-12-17)

- **Every lens now starts with `lens-`:** `/lens-brief`, `/lens-research`, `/lens-teach`, `/lens-decide`, `/lens-critique`, `/lens-spar`, `/lens-msg`, `/lens-write`, `/lens-digest`, `/lens-plain`. The bare names clashed with other skills (for example `/research` and `/review`). One fixed name works the same in Claude Code and Copilot, and typing `/lens` lists them all. `/lenses` keeps its name, and modifiers (`+brief` and the rest) are unchanged. Plugin installs: `/lenses:lens-brief`.
- **Upgrading:** run `./link.sh` once. It links the new names, and now offers to remove its old links (`~/.claude/skills/brief` and so on) instead of only reporting them; `copilot.sh` removes its own old links in `~/.copilot/skills`. The old names stop working.
- **`/lenses <name>`** still accepts a short name: `/lenses research` shows `lens-research`.

## 0.4.0 (2026-12-09)

- **No lens on by default:** a message that calls no lens now gets the AI's normal answer. Brief is opt-in: `./link.sh --brief on`, or `default=on` in `~/.config/lenses/config` for a plugin-only install. A missing config file, or a value other than `on`, now means off. `link.sh`, `copilot.sh` and the SessionStart hook all read it this way.
- **Upgrading:** if you want to keep Brief as your default, run `./link.sh --brief on`. Otherwise run `./link.sh` (or `./copilot.sh`) once so the CLAUDE.md import lines and Copilot's instructions file pick up the change. The plugin picks it up on its own.
- **Core rules, `/plain`, `/lenses`, Brief and README** reworded for the new default. `/lenses` now shows `Default: none` unless Brief is on.
- **Tests:** the script tests expect Brief off with no config file; the example prompts call `/brief` where they test Brief, and a new case checks that a message without a lens gets no Brief shape.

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
