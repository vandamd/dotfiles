---
name: implement
description: Research, agree, implement, clean up, and verify a concrete codebase change. Use when the user explicitly invokes /implement or $implement with a feature, fix, or refactor; do not use for read-only explanation, diagnosis, review, or planning.
---

# Implement

Take the requested change from evidence to a verified implementation. Preserve the
user's scope and the repository's established architecture.

## 1. Understand the repository

Before proposing a solution:

1. Read the nearest repository instructions and the relevant project documents.
2. Inspect the working tree and preserve unrelated changes.
3. Trace the existing implementation, neighbouring patterns, public interfaces,
   and verification commands.
4. Identify the decisions that materially affect behaviour, architecture,
   dependencies, data, security, accessibility, or user experience.

Do not stage, commit, push, publish, or make unrelated external changes unless the
user asks.

## 2. Research the solution

Research in proportion to the decision. Start with the installed source and the
repository's existing patterns. Check current primary documentation when library
behaviour, platform constraints, or best practices could have changed. Use
secondary sources only to locate or compare primary evidence.

Separate verified facts from inference. Do not create options merely for variety,
and do not add machinery solely to satisfy a tool when a documented framework
boundary is clearer.

Use the plan tool to create a concise working plan that includes research, the
decision checkpoint, implementation, cleanup, verification, and the final plan
audit. Update it as the work progresses.

## 3. Agree the approach

Before editing, explain the meaningful options and recommend one. Use the question
tool to ask the user which approach to take:

- use simple language;
- offer two or three mutually exclusive choices;
- put the recommendation first and explain its main trade-off; and
- ask only about a choice that would materially change the implementation.

If there is only one sound approach, use the question tool to confirm that proposed
solution instead of inventing weak alternatives. If the question tool is
unavailable, ask one concise question directly and wait.

Do not begin implementation until the user answers. After the answer, record the
selected solution in the plan and continue without asking again unless new evidence
would materially change it.

## 4. Implement the selected solution

Implement the complete agreed change. Prefer the smallest deep component or seam
that makes the required behaviour natural. Reuse existing patterns and public
interfaces before introducing a new abstraction. Match local naming, typing,
error handling, accessibility, and user-experience conventions.

Keep commentary concise and report material discoveries. Follow repository rules
about tests, manual testing, generated files, documentation, and external actions.
Update documentation when the implementation changes a durable interface,
architecture decision, setup step, or working convention.

## 5. Clean up the diff

After implementation, use the available `$cleanup` skill. Review the whole task
diff, while distinguishing pre-existing user changes from this implementation.
Remove generated-looking ceremony, needless wrappers, stale comments, type escapes,
temporary logging, defensive clutter, and unrelated formatting churn. Preserve the
agreed behaviour.

If `$cleanup` is unavailable, perform the same focused diff review and disclose the
fallback.

## 6. Verify and fix

Run targeted checks first when they provide faster evidence. Run `vp check` before
handoff when the repository supports Vite+. Otherwise run the repository's
documented equivalent and state why `vp check` did not apply.

Fix every failure or warning introduced by the implementation, then rerun the
affected checks. Do not hide diagnostics or expand into unrelated cleanup. Report
pre-existing failures separately. Run additional compilation or build checks when
the change's risk or repository instructions require them.

If verification fixes materially change the diff, review the affected diff again
using the cleanup criteria.

## 7. Audit against the plan

Before handoff, reread:

1. the user's original request;
2. the selected option;
3. the final working plan; and
4. the complete task diff.

Confirm that every planned outcome is present, no rejected option leaked into the
implementation, and no requested behaviour was lost during cleanup or fixes. Resolve
any mismatch before responding.

Lead the final response with the outcome. Briefly state what changed, what was
verified, what still needs the user's manual review, and any genuine limitation or
pre-existing diagnostic.
