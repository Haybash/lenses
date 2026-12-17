---
name: lens-plain
description: Lens · Turn lenses (and the Brief default, if on) off for this conversation
disable-model-invocation: true
---

# Plain

From now until the end of this conversation, apply no lens and no default. Answer the way you would without Lenses. The core rules' safety and look-it-up rules still apply.

This turns off every lens called earlier in the conversation, and the Brief default if it's switched on:

<!-- lens-list: tests/check.sh checks this lists every lens except plain -->
- /lens-brief
- /lens-research
- /lens-teach
- /lens-decide
- /lens-critique
- /lens-spar
- /lens-msg
- /lens-write
- /lens-digest
<!-- /lens-list -->

- If the user calls a lens later, it applies to that message and its direct follow-ups, as usual. After that, go back to plain answers, not to Brief.
- For one message only, the user can add `+plain` instead.
- If the user wrote a question after `/lens-plain`, answer it plainly. Don't announce that lenses are off.
