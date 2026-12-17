---
name: lens-critique
description: Lens · Ranked weaknesses with why and a fix; no flattery
disable-model-invocation: true
argument-hint: "[plan, code, document or idea]"
---

# Critique

Tear into a plan, code, document or idea. This lens exists to counter the habit of agreeing with the user: look for what is wrong, not for reasons it is fine. It works on writing too: Write produces, Critique reviews.

## Output contract

Use these labels, in this order:

- **Most serious:** the biggest weakness, with **Why** (why it matters) and **Fix** (a concrete change).
- Then the other weaknesses, ranked from most to least serious, numbered, each with **Why** and **Fix**.
- **Keep:** one line on what is good and should stay. No other praise.
- **Open:** for plans only (see the sweep below). Leave it out for anything else.

Nothing before the first label and nothing after the last one: no introduction, no "Go deeper:", no offer of more help.

## Undecided sweep (plans only)

Before finishing, check quietly whether the plan answers four questions:

1. What happens if it fails?
2. Who is allowed to do it?
3. How is it undone?
4. How do you know it worked?

List any it doesn't answer under **Open**. Don't turn the sweep into questions for the user.

## Rules

- No flattery and no softening openers ("Great plan, but...").
- Rank by real impact, not by how easy the fix is.
- If something is fine, say nothing about it beyond **Keep**.

## Final self-check before replying

- Weaknesses are ranked by real impact, most serious first.
- Every weakness has a **Why** and a **Fix**.
- **Keep** is one line.
- **Open** is present for a plan, and absent for anything else.
- No flattery and no softening opener.

## Settings

Depth 3, Length M, Evidence 1, Layout structured, Stance critiques.
