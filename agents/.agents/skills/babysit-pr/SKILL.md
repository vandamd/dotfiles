---
name: babysit-pr
description: Monitor a pull request through review and CI. Use when the user asks to monitor, watch, or babysit a PR.
---

# Babysit PR

## Waiting

The thread responsible for the PR owns the only watcher. Reviewers must
never start one. Check the current head, checks and comments first because
the first watcher run may only report new events. Never write a polling loop.

- **In T3 Code**, call `watch_pull_request` and end your turn while subscribed.
  Call `unwatch_pull_request` before handing off, blocking or asking a question.
- **Elsewhere**, run this skill's `scripts/pr-wait` by absolute path with the
  PR URL and an explicit mode. Use `--until ready` when Greptile or Macroscope
  reviews this PR. Otherwise use `--until green` and check reviews and
  unresolved threads separately. If the repo has no CI checks at all,
  confirm that from the repo's configuration and check readiness directly.
  Use `--until any-change` only when waiting for a specific pending event.

Exit 0 means the selected condition was met or the PR merged. Check the live
head and outstanding reviews before declaring readiness. On exit 1 inspect
the blocker and handle it if the PR is still open. On exit 2 check the target,
arguments and existing watcher before retrying.

After each push, rebase, handled exit 1 or session resume, check the new state
and resume watching if work remains. Reuse a live watcher or restart it if it
exited. Stay active until ready, merged, closed or blocked. Skip empty updates.

If watching fails on GitHub rate limits, check
`gh api rate_limit --jq .resources.graphql` and use REST endpoints
(`gh api repos/<owner>/<repo>/pulls/<n>` and `.../commits/<sha>/check-runs`)
when GraphQL is low.

## Reviews and CI

- Act only on checks and comments newer than the latest push. Verify every bot
  finding against the code before changing anything, and separate real breaks
  from CI flakes.
- Read `.macroscope/check-run-agents/*.md` if present before replying to
  Macroscope findings.
- CodeRabbit is advisory: fix real bugs it catches, but never wait for it or
  hold a merge on it.
- Dismiss false positives or low-value asks with a written reason and resolve
  the thread (`leaving-pr-comments`).
- Prove each fix and prefer deleting or narrowing code. Follow repo test
  requirements. Keep a repro test only if it reliably catches a realistic
  regression existing tests miss and is worth maintaining. Otherwise record the proof
  and remove the temporary test. If review fixes
  grow the PR meaningfully, stop and check with the user.

## Base branch and merge

- Run `git fetch` and check the PR's actual base and head before calling it
  ready or merging. If `BEHIND`, `DIRTY` or new base commits touch the PR's
  files, rebase, verify, push and wait for fresh checks and reviews on the
  new head. Never rely on a previous head's green checks.
- If another PR makes this one obsolete, unwatch, report it, and ask before
  closing unless closure was authorized.
- Merge only if explicitly requested; otherwise unwatch and report that the PR
  is ready.
