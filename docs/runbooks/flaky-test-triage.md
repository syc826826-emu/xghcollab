# Flaky test triage

How a check that fails only sometimes was diagnosed and fixed, and what we do
about flaky tests in general.

## What happened

Lab 06 added two demo tests to the pipeline to break it on purpose:

```ts
expect(1).toBe(2); // fails every time — the deliberate red
expect(Math.random()).toBeLessThan(0.5); // fails about half the time
```

The first one was the intended red; the second one is the flake. Across
re-runs of the `verify` job, the same commit flipped between green and red,
which is the worst kind of red: it teaches the team to re-run until green.

## Diagnosis

1. Re-ran the failing job: the failure was always the same assertion line.
2. Read the test: `expect(Math.random()).toBeLessThan(0.5)` depends on random
   input, so its result is a coin flip on every run — not a product bug, a bug
   in the test.
3. A test whose outcome depends on `Math.random()` (or on wall-clock timing)
   is non-deterministic by construction. Re-running cannot tell you whether a
   change broke anything.

## Fix

- Replaced the random assertion with a deterministic one (no `Math.random()`
  in unit tests) and removed the deliberately failing demo assertion.
- Kept the failing check visible on the pull request while the triage was in
  progress so the gate stayed red until the test was actually fixed.

## Preventing the next one

- A flaky test is a bug: triage it, fix it, do not re-run until green.
- Never use `Math.random()`, `Date.now()` or timers unseeded in unit tests; if
  randomness or time is part of the behaviour, inject it.
- If a flake can only be reproduced in CI, capture the run logs and the seeds
  before changing the test.

<!-- produced-by: Lab 06 — ci-gate -->
