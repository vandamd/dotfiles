---
name: effect
description: |
  Opinionated guide for building production TypeScript applications with Effect v4. Use when implementing Effect workflows, services, layers, schemas, configuration, schedules, caches, streams, HTTP clients, or tests.
license: MIT
metadata:
  compatibility: Checked against Effect 4.1.2. Verify APIs against the project's pinned v4 version.
---

# Effect

Use current Effect v4 APIs and the production defaults in this skill. Established project conventions still take precedence unless the task is explicitly changing them.

The API baseline is Effect 4.1.2. HTTP modules now import from `effect/http`, not `effect/unstable/http`; some APIs still carry `@stability unstable` despite the shorter path. Keep package versions pinned and inspect release notes when upgrading them. Align `@effect/vitest` with Effect and check its Vitest peer range; `@effect/tsgo` has its own version and supported compiler/linter matrix.

## Source Rule

Check these before guessing:

- the nearest `AGENTS.md` and any project-local Effect practices doc
- the project-pinned `effect` package source and version
- the matching section of the installed package's `ai-docs/src`, or the official [`LLMS.md`](https://github.com/Effect-TS/effect/blob/effect%404.1.2/LLMS.md) and [`ai-docs/src`](https://github.com/Effect-TS/effect/tree/effect%404.1.2/ai-docs/src) at the matching release tag
- current upstream Effect source and tests when the installed package and AI documentation do not answer the question

Prefer the pinned package when it differs from `main`. Do not rely on remembered v3 APIs or generic tutorials for v4 code.

## Topic Source Map

Read only the sources that match the task. Locate the equivalent paths in the installed package first; `node_modules/effect/src` is only the common layout.

- Data models, schemas, brands, variants, optional keys, or decoders: `ai-docs/src/01_effect/02_schema` and `src/Schema.ts`.
- Services, module surfaces, layers, errors, resources, and runtime wiring: `ai-docs/src/01_effect/03_services` through `06_running`, plus `src/Context.ts`, `src/Layer.ts`, and nearby tests.
- Runtime config, environment variables, `ConfigProvider`, or `layerConfig`: `src/Config.ts`, `src/ConfigProvider.ts`, and their tests. The official AI documentation does not currently have a dedicated config section.
- Retry, repeat, polling, backoff, jitter, or pacing: `ai-docs/src/06_schedule`, `src/Schedule.ts`, and schedule tests.
- Memoisation, per-key TTL caches, concurrent lookup deduplication, or batching: `src/Cache.ts`, `src/RequestResolver.ts`, `ai-docs/src/05_batching`, and nearby tests.
- Streams, event sources, async iterables, queues, pubsubs, pagination, or backpressure: `ai-docs/src/03_stream`, `src/Stream.ts`, `src/Queue.ts`, and `src/PubSub.ts`.
- Outgoing HTTP calls, status handling, or HTTP retries: `ai-docs/src/50_http-client` and `src/http/HttpClient.ts` with its tests.
- Effect tests, virtual time, concurrency synchronisation, or fakes: `ai-docs/src/09_testing`, `src/testing`, and the relevant module tests.

If a task spans several topics, inspect every matching source group before editing.

## Core Defaults

- Compose workflows with `Effect.gen(function* () { ... })`.
- Define public service methods and non-trivial internal service methods with `Effect.fn("Domain.operation")`.
- Use `Effect.fnUntraced` only for internal helpers where stack-frame/span metadata is intentionally unnecessary.
- Prefer `Context.Service` for application services when the codebase has not standardized on another current service-tag style.
- Build real service implementations with `Layer.effect(Service, Effect.gen(...))` and return `Service.of({ ... })`.
- Model records with `Schema.Struct(...)` plus a same-name `interface`.
- Model typed Effect errors with `Schema.TaggedError`.
- Read runtime config through `Config`, not direct `process.env` access in application logic.
- Use `Schedule` for retry, repeat, polling, pacing, and backoff policies.
- Use `Stream` for effectful sources that emit many values over time and need pull, backpressure, interruption, or transformation.
- Prefer Effect HTTP client modules for outgoing HTTP in Effect applications when their typed errors, layers, and client transforms are useful.
- Prefer Effect-aware tests, explicit layers, and deterministic synchronization over sleeps.
- Prefer decoders and `schema.makeEffect(...)` at untrusted boundaries; reserve throwing `schema.make(...)` for trusted construction, and never use casts to skip validation.

## Quick Selection Guide

- Ordinary object record: `Schema.Struct(...)` plus same-name `interface`.
- Scalar ID/value object: constrained branded schema.
- Internal workflow decision or state: `Data.TaggedEnum<...>` plus `Data.taggedEnum<...>()` constructors and exhaustive `$match`.
- Reusable boundary-crossing tagged variant: `Schema.TaggedStruct(...)` plus same-name `interface`.
- Boundary-crossing tagged union: `Schema.TaggedUnion(...)` with `.cases`, `.guards`, and `.match`.
- External/custom discriminator such as `type`: `Schema.Struct({ type: Schema.tag("variant"), ... })` plus `Schema.toTaggedUnion("type")` when union helpers are needed.
- Expected typed failure: `Schema.TaggedError`.
- Unknown boundary payload: `Schema.decodeUnknownEffect(...)`.
- Service boundary: `Context.Service<Service, Interface>()(...)` plus `Layer.effect(...)` plus `Service.of(...)`.
- Public or non-trivial internal service method: `Effect.fn("Domain.operation")`.
- Runtime configuration: `Config` recipes read in layers; override with `ConfigProvider` in tests.
- Event source: `Stream` consumed with `Stream.runForEach(...)` and forked with `Effect.forkScoped` in the owning layer.
- Queue-backed event source: `Queue` for the producer boundary, `Stream.fromQueue(...)` for consumers.
- Broadcast event source: `PubSub` / `Stream.fromPubSub(...)` or `SubscriptionRef` for latest-value state.
- Polling worker: `runPass().pipe(Effect.repeat(Schedule.spaced(...)))`, with typed pass failures handled before repeat.
- Retry transient operation: `Effect.retry(...)` / `Effect.retryOrElse(...)` with a bounded `Schedule`.
- Keyed lookup cache with TTL and concurrent-lookup dedupe: prefer `Cache.make(...)` / exit-aware `Cache.makeWith(...)` when their lifecycle and eviction model fit.
- Memoize a single effect result: `Effect.cached(...)` / `Effect.cachedWithTTL(...)`.
- Batch N keys into one backend call (only when a real batch endpoint exists): `Effect.request(...)` + `RequestResolver`.
- HTTP request in an Effect application: prefer Effect `HttpClient` plus request/response schema decoding.
- HTTP resource ownership: apply `HttpClient.withScope` to the client and consume its response within the owning scope; `Effect.scoped` alone does not attach a request to that scope. Keep scopes short enough to release rejected or unread bodies promptly.
- HTTP deadline: `HttpClient.timeout` bounds the wrapped client until it returns a response; plain clients return after headers. Include body consumption in a workflow deadline when the whole download must be bounded.
- HTTP transient retry: `HttpClient.retryTransient(...)`.
- Time-sensitive test: `TestClock`, not real sleeping.
- Concurrent/background test synchronization: `Deferred`, `Queue`, `Latch`, `Ref`, or explicit test hooks.

## Boundary Rules

- Keep HTTP handlers thin: decode input, read context, call services, map typed errors to transport responses.
- Keep business rules in services or domain functions, not transport handlers.
- Wrap HTTP clients, SDKs, CLIs, and external integrations in named effects at adapter boundaries.
- Decode persisted rows with Schema or SQL-specific helpers when values are not trivially trusted.
- Keep provider/network calls outside authoritative database transactions.
- Catch or retry only when the current boundary has a truthful response.
- Retry only when the operation has proven idempotency.
- Let exhausted failures remain visible unless the boundary has a real fallback.
- Preserve distinctions between invalid input and transient failures when recovering; a permanent fallback must not swallow retryable errors.
- Place deadlines inside the region that owns compensation. An outer timeout interrupts its inner effect, so an inner `tapError` does not observe the timeout as a typed failure. Use finalisers or failure-aware `onExit` when cleanup must also run on interruption.

## Do Nots

- Do not use `as any`, non-null assertions, or unchecked casts to silence Effect typing problems.
- Do not introduce `Schema.Class` or `Schema.TaggedClass` as default app data-modeling patterns.
- Do not hand-roll `_tag` error classes when `Schema.TaggedError` fits.
- Do not use cause-level recovery when typed-error recovery is enough.
- Do not use `Layer.mergeAll(...)` or `provideMerge(...)` as blind make-it-compile tools.
- Do not hide required application authority, credentials, persistence, transports, or external services behind `Context.Reference` defaults.
- Do not add arbitrary `Effect.sleep(...)` to tests when a deterministic synchronization primitive is available.
- Do not hand-roll Map/TTL/prune caches or in-flight dedupe when `effect/Cache` fits.
