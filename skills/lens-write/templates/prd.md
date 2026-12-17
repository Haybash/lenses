# PRD template

Use for: a product requirements document. It says what to build and for whom, not how to build it. It's written to be the source for a spec-driven build (for example OpenSpec), so tools read its requirement IDs.

Where this template and the "read as written by a person" rules clash, the template wins: requirements are a list, one per line, each with its ID, because tools parse them. Problem and Users stay in prose.

**Purpose:** one sentence: what the product or feature is and why now.
**Status / owner / date:** `[TODO]` where unknown.

## Problem
What's wrong or missing today, and who it affects. Use given numbers; `[TODO: figure]` otherwise.

## Users
Who uses it and what they're trying to get done. A short paragraph per kind of user.

## Goals and non-goals
Goals: what success looks like, with a measure if the material gives one. Non-goals: what this deliberately won't do.

## Requirements
Group by capability (one feature area). Give each capability a short uppercase prefix.

### <Capability name> (PREFIX)

- **PREFIX-01 <short name>:** The system SHALL <one behaviour>.
  - WHEN <situation> THEN <expected result>
- **PREFIX-02 <short name>:** The system MUST <one behaviour>.
  - WHEN <situation> THEN <expected result>

Rules for this section:
- One behaviour per requirement. An ID is letters, a dash and a number (`WATER-01`). Once the PRD is shared, never renumber or reuse an ID; mark a dropped one "(removed)".
- Use SHALL or MUST. "Maybe" and "someday" ideas aren't requirements: put them under Later.
- At least one WHEN/THEN example per requirement; each one becomes a test.
- No technical choices (database, framework, library, file format). Those are decided when the work is designed. The only exception is a hard limit the material states, and that goes under Constraints.
- Where the material is unclear, write `[TODO: <question>]` in the requirement and list the question under Open questions. Don't guess.

## Constraints
Limits the material gives: platforms, offline use, privacy, legal, deadlines, budget. Not technical preferences.

## Later
Ideas mentioned but not in this version, as a plain list with no IDs. An idea gets an ID when it moves into Requirements.

## Open questions
A numbered list: the question, who can answer it, and the requirement IDs it blocks.

## Milestones (optional)
Leave this out when the project keeps a separate build plan made from the finished PRD. Otherwise add it only when there are too many requirements to build and review in one go. A table: milestone, requirement IDs, depends on. Every ID sits in exactly one milestone, and the first milestone is the smallest thing that works end to end.
