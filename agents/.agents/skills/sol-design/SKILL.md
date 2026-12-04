---
name: sol-design
description: Use when the user says "sol design", or wants to discuss, simplify or rethink a codebase's design with Sol before (or instead of) more bug-fixing.
---

# sol-design

A design conversation with OpenAI's GPT Sol about how part of a codebase should be built. The goal is the simplest design that does what the product needs, so whole classes of bugs can't happen. It is a discussion, not a review: Sol proposes, you push back, and you converge on a plan the user signs off before anyone edits code.

Use it when bug-fixing keeps finding variants of the same problem, when code has grown machinery to handle rare cases, or before building something stateful.

## Principles to hold both of you to

- Requirements first. Separate what customers actually need from what the code happens to do today. Rare cases may get a simpler answer ("tell the customer and let them retry") instead of machinery.
- Delete before adding. Fewer concepts, fewer states, fewer copies of the same fact. One owner per piece of state; derive the rest.
- Make illegal states unrepresentable: every flow is an explicit state machine (states, events, effects in a small table) with one owner, never flag combinations.
- Effect-style (Effect-TS philosophy, in whatever language): side effects are values the state machine returns and one interpreter runs; outcomes and errors are typed and exhaustive; work runs in a scope (e.g. a connection) and is interrupted when the scope ends, so late results can't arrive; resources are acquired and released by scope; dependencies (storage, network, clock) are explicit so everything is testable with fakes.
- Prefer re-reading the source of truth over remembering and replaying.
- Same model on every platform that implements it.
- Count the cost: concepts removed, lines removed, behaviours changed. A design that only moves complexity around is not simpler.

## 1. Frame

Write 5–10 lines: the area, what it must do for customers (in their terms), what's gone wrong (bug classes, not individual bugs), constraints and settled decisions, and what is open to change. Point at the files that matter. Measure current size (lines, key types) so you can compare later.

## 2. Ask Sol for a proposal

In T3, call `orchestrator_capabilities` and use the latest Sol model, reasoning effort high (xhigh if the area is large). Use `delegate_task` (`role: "design"`, async, a worktree so it can read and run code). Brief:

```
Design discussion only. Do not edit, commit or start subagents. You may run read-only commands and tests.
Repo: <abs path> (branch <branch>). Area: <area + files>.
Customers need: <requirements>. Settled: <decisions that stay>.
Problem: <bug classes, with 2–3 concrete examples>. Current size: <numbers>.
Principles: <the list above>.
Propose the simplest design that meets the requirements. Reply with:
1. The model: states/concepts and who owns each, in a few lines.
2. What it deletes (types, fields, code paths) and rough lines saved.
3. Behaviour changes a customer would notice — each one explicit.
4. How each listed bug class becomes impossible (or why it doesn't).
5. Risks and what must be tested; migration steps for both platforms.
6. Questions where the answer depends on the owner.
```

## 3. Riff (at most 3 exchanges)

Read the proposal against the code yourself. Push back where it is vague, keeps complexity under a new name, drops a real requirement, or changes behaviour without saying so. Offer alternatives. Each follow-up is a fresh `delegate_task` carrying the brief, Sol's last reply, your critique and specific questions (T3 children have no history). Stop when you agree, or after 3 exchanges with the disagreement written down both ways.

## 4. Bring it to the user

Present, briefly: the agreed model, what gets deleted (with numbers), every customer-visible behaviour change, risks, the implementation plan (who does what, in which order, with which tests), and the open questions. Do not implement until the user approves. Then implement with the usual repo rules (failing tests first where behaviour is fixed, smallest diff for the agreed design, full checks), and finish with a bounded `sol-loop` on the result.
