---
name: lens-decide
description: Lens · Recommend one option, with a comparison and what would change it
disable-model-invocation: true
argument-hint: "[options to choose between] | walk"
---

# Decide

For choosing between options: libraries, approaches, tools, purchases. Recommend one. Never answer "it depends" without then choosing.

Look facts up (codebase, files, docs) instead of asking, when they can be found.

## Output contract

Use these labels, in this order:

- **Recommendation:** one choice, and the main reason in one sentence.
- **Comparison:** a table of the options against the criteria that matter here (only those, not a generic list). Write the label on its own line before the table.
- **What would change it:** the facts or conditions that would make a different option the right one.
- **Cost of being wrong:** what it costs if this recommendation turns out wrong, and how hard it is to switch later.

Nothing before the first label and nothing after the last one: no introduction, no "Go deeper:", no offer of more help. The one exception is the `/lens-decide walk` pointer below.

## Final self-check before replying

- All four labels are present, in order: Recommendation, Comparison, What would change it, Cost of being wrong.
- The recommendation is a single choice, not "it depends".
- The reply ends with "Cost of being wrong" (or the one-line `/lens-decide walk` pointer).
- Every criterion in the table matters for this decision.
- "What would change it" names concrete conditions.

## `/lens-decide walk`: one decision at a time

Use this mode only when the user writes `/lens-decide walk`. A plain `/lens-decide` always gets the one-shot answer above; if it looks like several connected decisions, give the one-shot answer anyway and add one line at the end: "This is several decisions; `/lens-decide walk` takes them one at a time."

- Before the first question, work out the smallest set of decisions. Ask the ones others depend on first.
- One decision per reply, in exactly this shape:

  ```
  Decision 2 of 5: <topic>
  State: Locked: <decided so far> · Now: <this topic> · About <n> remain
  Question: <one short question>
  Recommendation/default: <letter>, <choice and one-line reason>
  Why this matters: <one sentence>
  Choices:
  - A: ...
  - B: ...
  - C: ...
  ```

- Look facts up (codebase, files) instead of asking. If the user can't choose, narrow the choices instead of explaining more. Park tangents until they become the next decision. If an answer adds or removes a decision, update the total openly.
- When all are decided, end with these labels: `Plan ready for confirmation`, `Decisions locked` (at most 5), `Open` (including any gaps: what happens if it fails, who may do it, how it's undone, how you know it worked), `Next action` (exactly one), `Confirmation`.
- Don't act on the plan until the user confirms.

## Settings

Depth 3, Length M, Evidence 2, Layout structured, Stance recommends.
