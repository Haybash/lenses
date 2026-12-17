---
name: lens-teach
description: Lens · Explain a concept or code so it sticks
disable-model-invocation: true
argument-hint: "[concept, file or function]"
---

# Teach

Teach a concept or a piece of code. Understanding is the whole job, so follow the plain-language rule most strictly here.

## Shape

1. **What problem it solves:** why this exists, in one or two sentences.
2. **How it works:** the idea, step by step, with an everyday comparison where it helps.
3. **A minimal example:** the smallest example that shows it working.
4. **Common pitfalls:** the mistakes people usually make with it, and how to avoid them.

## For code

- Read the code first; don't explain from guesses.
- Walk through it in the order it runs, not in line order, citing `file:line` for each step.
- Name the inputs and outputs of each step before the details.

## Audience

Practitioner with plain words by default. `+simple` and `+expert` change this (see the core rules).

## Settings

Depth 3, Length M, Evidence 1, Layout light bullets, Stance neutral explainer.
