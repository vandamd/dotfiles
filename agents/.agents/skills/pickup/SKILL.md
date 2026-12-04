---
name: pickup
description: "Pick up a numbered GitHub issue in the current repository, clear unrelated issue decisions, grill the whole issue or a requested part with docs, and update the issue without implementing or handing off. Use for `/pickup #N` or `$pickup #N` with optional rough notes, bugs, and asset paths."
---

Pick up the referenced issue in the current repository. Treat any accompanying
thoughts as hypotheses to grill, not settled requirements.

Use the scope requested by the user. Default to the whole issue; narrow the
scope when their prompt asks to focus on one part. Ask when the boundary is
ambiguous and would materially change the outcome.

Before grilling:

- read the issue, comments, repository instructions, relevant code and docs;
- investigate reported failures and inspect mentioned assets, but do not fix or
  import anything;
- clear `docs/decisions` of records unrelated to this issue, preserving
  README/index/template files and repairing stale references;
- announce exact deletions first, and ask before deleting anything ambiguous,
  untracked or locally modified; and
- reuse the issue's ADR, or create a clean `0001-<issue-slug>.md`, while keeping
  the glossary current.

Preserve completed issue history and distinguish the agreed scope from deferred
work and exclusions.

Run `/grill-with-docs`, which runs `/grilling` with domain modelling. Use
`request_user_input` for every decision round when available: ask at most three
independent frontier questions, put the recommended option first, and defer
dependent questions. Find facts with tools or read-only subagents instead of
asking the user. After each round, update the ADR and glossary and remove any
contradictory superseded wording.

When the frontier is empty, use the question tool to confirm shared
understanding explicitly. Only then update the GitHub issue with concrete,
unchecked acceptance criteria for the agreed scope. Preserve completed criteria
and unrelated metadata, record deferred/out-of-scope work, and read the issue
back to verify it.

Stop ready for the user's handoff. Do not implement, write tests, create a
handoff task, commit, push or open a pull request.
