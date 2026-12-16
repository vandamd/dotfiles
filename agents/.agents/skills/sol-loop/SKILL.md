---
name: sol-loop
description: Use when the user says "sol loop".
---

# sol-loop

Have a second model review your code in a loop before (or after) opening a PR.

Make the smallest possible changes to satisfy the reviewer. Push back on scope
creep. If the PR size starts to grow meaningfully from review changes, stop
immediately.

## Reviewer

Use OpenAI's latest GPT Sol model (via `delegate_task` with `role: "review"` in
T3 Code, or a native Sol subagent outside T3), unless the user names another
model. Use one reviewer at a time and forbid it from starting subagents.
If the requested reviewer is unavailable, report the blocker without
substituting a different model.

Keep the reviewed files unchanged while waiting. A timeout, error, missing
reply or missing verdict cannot count as approval. Before retrying, confirm
the previous reviewer has stopped. Retry within the round budget with the
same scope and outstanding findings. If the review cannot complete, stop
and report the blocker.

## Budget

- Up to 3 rounds (up to 5 for security, auth, permissions, data loss, or
  concurrency, or if the user asks).
- Always obtain an initial verdict. After approval, nits and edits limited
  to docs, comments, formatting or deleting redundant tests need no new round
  unless they change behaviour.

## 1. Scope

Check `git status --short` and keep unrelated changes out of scope (stop and
ask if they overlap). Find the base commit (`git merge-base HEAD
origin/<base-branch>` after `git fetch origin`, or `HEAD` for uncommitted work
only). Run the relevant checks before sending for review.

## 2. Review brief

Send this brief in round 1:

```
Review only. Do not edit, commit, push, comment on PRs, or start subagents.
Repo: <abs path>
Base: <sha> (diff with `git diff <base> [-- <paths>]`, plus untracked files in `git status --short`)
Intent: <1-2 sentences>
Out of scope: <scope>
Checks: <results; note missing or pre-failing>

Read surrounding code. Find real bugs, broken callers, or mismatches with intent.
Skip style unless it hides a bug. Favor the smallest change.
Flag unneeded code, guards, or low-value tests (say whether to delete, trim, or fold).
Do not ask for tests on rare edge cases, UI polish, or nits. Only ask for a test if you name the realistic regression and why existing checks miss it.

Severity: blocker (intent is broken), should (real bug callers will hit), nit (everything else).
Reply format:
VERDICT: APPROVE or CHANGES
S1 [blocker|should|nit] <file>:<line> <issue>. Fix: <suggestion>
```

## 3. Handle findings

Verify each finding and its severity yourself. Rare edge cases, other paths,
or bare "add a test" asks are nits no matter how they are labeled.

- **Agree:** Make the smallest fix (prefer deleting or narrowing code over
  adding helpers, caches, or options) and prove it works. Follow repo test
  requirements. Keep a repro test only if it reliably catches a realistic
  regression existing tests miss and is worth maintaining. Otherwise record
  the proof and remove the temporary test.
- **Disagree:** Reply with concrete evidence (`file:line`, test, or output).
- **Nit or out of scope:** Decline in one line and note it as a follow-up.

Re-run checks and `git diff --shortstat <base>`. If the PR grew meaningfully
from review changes, stop immediately and check with the user before doing more.

## 4. Follow-up rounds

Within budget, run another round if a blocker or `should` remains, the
reviewer requested changes, or the current behaviour differs from what
the reviewer approved. Keep finding IDs and outcomes across rounds.

Send a fresh review task (or follow up the saved subagent) with the original
brief, what you fixed or disputed (with evidence), and the diff since the last
round. Ask the reviewer to check only open findings and changed code, and mark
each old ID as `resolved` or `still open: <reason>`.

## 5. Finish

- **Approved:** The reviewer explicitly returned `VERDICT: APPROVE` for the
  current behaviour and no blockers or `should` items remain.
- **Stuck or out of rounds:** Summarize both sides in 2-3 lines each and let
  the user decide. Hitting the round limit is not approval.

Do not push during the loop. After approval, push only when authorised by
the user's request or the invoking workflow. Keep review credits and model
attribution out of PR titles and descriptions.

Report the verdict, rounds, diff size before and after, fixes, declined
findings and push status to the user.
