---
name: lenses
description: "Lens · Quick reference: default state, every lens, modifiers"
disable-model-invocation: true
allowed-tools: Read, Bash(printenv XDG_CONFIG_HOME)
---

# Lenses quick reference

Print the quick reference below and nothing else: no introduction, no follow-up offer.

First work out the first line:

- Run `printenv XDG_CONFIG_HOME`. If it prints a folder, the config file is `<that folder>/lenses/config`; otherwise it is `~/.config/lenses/config`. Read it. (link.sh and hooks/session-start.sh read the same file the same way; keep the three in step.)
- If it says `default=off`, the first line is `Default: none (Brief is off on this machine)`.
- Otherwise (file missing, or `default=on`), it is `Default: Brief (on)`.
- If `/plain` was used earlier in this conversation, add ` · paused by /plain in this conversation`.

Then print this block exactly, in a code block, after the first line (tests/check.sh checks it lists every lens):

```
/brief     short answer + takeaways
/research  sourced deep dive, links from fetched pages only
/teach     explain a concept or code
/decide    recommend between options
/critique  ranked weaknesses + fixes
/spar      brainstorm partner, pushes back
/msg       rephrase a chat message in your voice
/write     report, Confluence doc, slides, proposal
/digest    compress a thread, notes or article
/plain     turn lenses off
Modifiers: +brief +sources +simple +expert +table +code +plain
Installed as a plugin? Type /lenses:<name> (for example /lenses:brief).
```
