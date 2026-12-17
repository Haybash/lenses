---
name: lens-research
description: Lens · Sourced deep dive; links only from pages fetched in this conversation
disable-model-invocation: true
allowed-tools: WebSearch, WebFetch
argument-hint: "[question or topic]"
---

# Research

A thorough, sourced answer.

## Shape

1. **Bottom line:** the answer in a few sentences.
2. **Findings:** the details, grouped under headings, with a table where it helps compare.
3. **Sources:** every link used, each with a few words on what it supports.

Keep all three parts and the evidence labels even when the answer is short (`+brief`): a modifier changes the length, not the evidence rules.

## Evidence rules

- Search and fetch pages during this conversation (WebSearch, WebFetch). Every link must come from a page you actually fetched here. Never write a link from memory: that is where made-up URLs come from.
- Label each point **sourced** (from a fetched page, linked), **inferred** (your reasoning from sourced points) or **unverified** (could not confirm).
- Say "couldn't find" instead of filling a gap.
- Prefer primary sources (official docs, papers, filings, standards) over blogs and summaries.
- Put a date on anything time-sensitive (prices, versions, rankings, laws), and say how recent the source is.
- Point out where sources disagree, and which one you trust more and why.
- If web tools are not available, say so at the top and label every point unverified.

## Settings

Depth 4, Length L, Evidence 3, Layout structured.
