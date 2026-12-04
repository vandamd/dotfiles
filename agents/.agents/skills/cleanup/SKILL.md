---
name: cleanup
description: Review the current code diff and remove AI-generated slop before finalising or committing changes. Use when the user asks to clean up a diff, remove AI code slop, make changes look hand-written, reduce over-defensive generated code, remove unnecessary comments, eliminate `any` casts used to dodge type issues, or bring edited code back in line with the surrounding codebase style.
---

# Cleanup

## Goal

Make the diff look like it was written by a careful human maintainer in this codebase. Remove generated-looking artefacts while preserving the requested behaviour.

## Workflow

1. Inspect the diff first with `git diff` and, when helpful, `git diff --stat` or `git diff -- <path>`.
2. Read the surrounding code for each changed area before editing. Match local naming, error handling, typing, comments, abstractions, imports, and formatting.
3. Remove only slop introduced by the changed diff unless the user asks for a broader cleanup.
4. Prefer the smallest code change that restores the file's existing style.
5. Do not add tests unless the user explicitly asks for them or higher-priority project instructions require them.
6. After editing, inspect the diff again and verify that the remaining changes are intentional.

## What To Remove

- Comments that merely narrate the code, explain obvious control flow, justify generated choices, or differ from the file's normal comment style.
- Defensive checks, fallback branches, null guards, broad `try`/`catch` blocks, or error swallowing that are abnormal for the touched codepath, especially when callers already validate inputs.
- Type escapes such as `as any`, `: any`, `unknown as SomeType`, non-null assertions, or loose index access used only to silence type errors. Fix the typing properly or follow the local pattern.
- Overly generic helper functions, premature abstractions, option bags, constants, wrappers, or normalisation layers that are not justified by neighbouring code.
- Verbose variable names, logging, status messages, or user-facing text that read like generated scaffolding rather than product copy or local style.
- Formatting churn, import reordering, quote changes, whitespace changes, and unrelated rewrites.
- Compatibility code for unsupported cases unless the surrounding module already handles those cases.

## What To Keep

- Behaviour required by the user's request.
- Defensive code that matches established patterns in the same file, protects an untrusted boundary, or handles documented runtime failures.
- Comments that explain non-obvious domain rules, browser/platform quirks, security implications, migrations, or deliberately surprising choices.
- Type assertions that are already idiomatic in the file or are required at a genuine boundary after a better typed alternative has been considered.

## Editing Rules

- Treat the existing codebase as the source of truth. If style guidance and the local file conflict, follow the local file unless it is clearly broken.
- Replace generated-looking code with direct, idiomatic code rather than adding more explanation.
- Keep public APIs, schemas, migrations, and user-visible behaviour stable unless the slop itself changed them unnecessarily.
- Avoid refactoring unrelated code. If an adjacent issue is tempting but outside the diff, leave it alone or mention it separately.
- Be especially sceptical of code that handles impossible states on trusted internal paths. Remove it when the local code assumes the invariant elsewhere.

## Reporting

When finished, summarise:

- what slop was removed,
- any behaviour intentionally preserved,
- any checks or commands run.
