# Confluence design doc template

Use for: proposing how to build something, before building it.

**Purpose:** one sentence: what is being designed and why now.
**TL;DR:** the chosen approach in 2–3 sentences.
**Status / owner / reviewers / date:** `[TODO]` where unknown.

## Problem
What's wrong or missing today, and who it affects. Include numbers if given.

## Goals and non-goals
What this design must do, and what it deliberately won't.
<!-- Note for the writer, not for the document: for a builder-verifier-workflow plan, risky steps add Scope boundaries blocks here (see SKILL.md, Builder-verifier plans). -->

## Proposed design
How it works: components, data flow, interfaces. A diagram link or a table where it helps.

## Alternatives considered
A table: option, pros, cons, why not chosen.

## Risks and open questions
What could go wrong, and what's still undecided.

## Rollout
A table, one row per step in build order, so it can be used directly as a milestone list:

| Step | Delivers | AC | Depends on | Done when |
|---|---|---|---|---|
| 1. Short name | What this step adds | Acceptance criteria or requirement IDs it covers | Earlier steps, or `none` | The check that shows it worked |

Under the table, two short lines:
**Tested:** how the change is tested.
**Undo:** how it's undone if it fails.

<details><summary>Details</summary>
Schemas, API shapes, calculations.
</details>
