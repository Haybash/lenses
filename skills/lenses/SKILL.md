---
name: lenses
description: "Lens · Quick reference: default state, every lens, modifiers; /lenses NAME or /lenses modifiers for details"
disable-model-invocation: true
allowed-tools: Read, Bash(printenv XDG_CONFIG_HOME)
argument-hint: "[lens name] | modifiers"
---

# Lenses quick reference

Three views, picked by what follows `/lenses`:

- nothing (or `lenses`): the quick reference
- `modifiers`: the modifiers view
- a lens name (`research`, `lens-research`, `/lens-research` or `lenses:lens-research`, in any case): that lens's view. A name without the `lens-` prefix gets it added, so `research` means `lens-research`
- anything else: one line, `No lens called "<what they typed>". Lenses: lens-brief, lens-research, lens-teach, lens-decide, lens-critique, lens-spar, lens-msg, lens-write, lens-digest, lens-plain. Or try /lenses modifiers.`

Print only the view: no introduction, no follow-up offer, no "Go deeper:". If this was typed as `/lenses:lenses` (a plugin install), write every command in the views with that prefix: `/lenses:lens-research`, not `/lens-research`.

## The quick reference (`/lenses`)

First work out the first line:

- Run `printenv XDG_CONFIG_HOME`. If it prints a folder, the config file is `<that folder>/lenses/config`; otherwise it is `~/.config/lenses/config`. Read it. (link.sh and hooks/session-start.sh read the same file the same way; keep the three in step.)
- If it says `default=on`, the first line is `Default: Brief (on)`.
- Otherwise (file missing, or `default=off`), it is `Default: none (normal answers; Brief is off on this machine)`.
- If `/lens-plain` was used earlier in this conversation, add ` · paused by /lens-plain in this conversation`.

Then print this block exactly, in a code block, after the first line (tests/check.sh checks it lists every lens):

```
/lens-brief     short answer + takeaways
/lens-research  sourced deep dive, links from fetched pages only
/lens-teach     explain a concept or code
/lens-decide    recommend between options
/lens-critique  ranked weaknesses + fixes
/lens-spar      brainstorm partner, pushes back
/lens-msg       rephrase a chat message in your voice
/lens-write     report, Confluence doc, slides, proposal, PRD
/lens-digest    compress a thread, notes or article
/lens-plain     turn lenses off
Modifiers: +brief +sources +simple +expert +table +code +plain
Details: /lenses <name> for one lens, /lenses modifiers for the modifiers
Installed as a plugin? Type /lenses:<name> (for example /lenses:lens-brief).
```

## One lens (`/lenses <name>`)

Read that lens's own file and describe it from that file alone, so the view never goes out of date. The file is `<name>/SKILL.md` in the folder that holds this skill's folder: if this skill is at `.../skills/lenses/SKILL.md`, read `.../skills/<name>/SKILL.md`. If you can't tell where this skill is, read `~/.claude/lenses/skills/<name>/SKILL.md`.

Print this shape, in plain Markdown (not a code block), under 200 words:

**/<name>** · its `description`, copied character for character, without the "Lens · " prefix

- **Use it for:** one sentence, from the file's opening lines.
- **Call it:** `/<name>` with its argument hint, plus any variants the file defines (such as `/lens-decide walk`, `/lens-write doc` or a tone after `/lens-msg`).
- **You get:** the parts or labels of its answer, in order, as its Shape or Output contract gives them. For a rewrite lens (msg, write, digest), say it rewrites the text you give it and never answers it.
- **Key rules:** the 2 to 4 rules in the file that most change the answer.
- **Settings:** each setting from its `## Settings` line, with what that level means from the Settings table in the core rules (for example "Depth 4 (exhaustive) · Length L (as needed) · Evidence 3 (every claim from a page fetched in this conversation)"). If the file has no `## Settings` section (Msg and Plain don't), write exactly "None listed." Never work out levels it doesn't state.
- **Modifiers:** search the whole file, not just one section, for every sentence that names a modifier (`+brief`, `+sources`, `+simple`, `+expert`, `+table`, `+code`, `+plain`) and give each one's rule (Research, for example, keeps its three parts and evidence labels with `+brief`). Only if there are none, write exactly "All modifiers apply; see /lenses modifiers." for an answer lens, or "Modifiers never change its rewrite rules; see /lenses modifiers." for a rewrite lens (msg, write, digest).

Use only what the file says; don't add rules it doesn't have, even ones from the core rules. For `plain`, leave out **You get** and **Key rules**; say what it switches off, and for how long.

## The modifiers view (`/lenses modifiers`)

Print this table and the rules under it exactly (tests/check.sh checks the table lists every modifier in core.md). Every line restates core.md's Modifiers and Precedence sections; change them together.

| Modifier | What it changes | Example |
|---|---|---|
| `+brief` | Length: short, up to about 200 words | `/lens-research +brief is Rust faster than Go?` |
| `+sources` | Evidence: every claim from a page actually fetched in this conversation, never from memory | `what changed in Python 3.14 +sources` |
| `+simple` | Audience: newcomer; no unexplained jargon, shorter sentences, everyday comparisons | `/lens-teach +simple what is DNS` |
| `+expert` | Audience: expert; technical terms without explanations | `how large is the galaxy +expert` |
| `+table` | Layout: structured, with a table | `/lens-decide Postgres or SQLite +table` |
| `+code` | Code or diff only, no prose | `/lens-teach +code debounce in JavaScript` |
| `+plain` | No lens and no Brief, for this message | `+plain what's the capital of Peru` |

- A modifier lasts for one message. To keep it, say so in words ("keep it simple from now on").
- It works with any lens or with none, anywhere in the message, and several combine: `/lens-research +brief +sources`.
- It changes one setting and leaves the rest: `/lens-research +brief` is still sourced and thorough, just short.
- It never overrides a lens's own rules: `+table` won't turn a `/lens-msg` rewrite into a table.
- `+simple` and `+expert` both set Audience; if both appear, the last one wins.
- `+plain` is the exception: it switches off the lens and Brief for that message.
