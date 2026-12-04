---
name: tdd-loop
description: Use when implementing a feature or fixing a bug in code that can be tested, to enforce a strict RED-GREEN-REFACTOR loop (failing test first, minimal code, refactor, commit). Do not use for documentation, configuration-only changes, one-off scripts, or exploratory spikes that will be thrown away.
scope: base
---

# TDD loop

## Before the loop

- The project has a test runner and a green baseline. If the suite is red, stop and
  fix or quarantine first.
- You can run a single test file or test name fast.

## The loop: one behavior at a time

1. **RED**: write the smallest test that expresses the next behavior. Run it. It must
   fail, and fail for the right reason (assertion, not import or syntax).
2. **COMMIT RED**: commit only the failing test with `just red "<msg>"` (or
   `RED=1 git commit ...`). The hook rejects `src/` and a suite that passes.
3. **GREEN**: write the minimal production code that makes it pass. No extra features.
4. **COMMIT GREEN**: commit the code with `just commit "feat: ..."` (or `fix: ...`).
5. **REFACTOR**: improve names and structure with the test green. Re-run and
   commit separately if it adds value.
6. Repeat for the next behavior.

The PR keeps both commits: the `test:` RED before the `feat:`/`fix:` GREEN. A
squash changes the base branch history, not the evidence shown in the PR.

## Rules

- Never write production code before a failing test for it.
- Never use `--no-verify`; if RED is rejected, fix the test or the staging.
- RED commits touch only tests (or `RED_PATHS`); never `src/`.
- One new test at a time. Do not batch a dozen failing tests.
- Test behavior, not implementation details.
- Keep tests deterministic: no network, no clock, no order dependence.
- If it cannot be tested directly (UI, infra, one-off script), say so and use the
  closest verification: dry-run, snapshot, integration check.

## Legacy code

Characterize first: pin current behavior with a test, then refactor, then add the new
behavior. Do not mix the refactor and the feature in the same commit.

## Anti-patterns

- Test written after the code, then "watching" it pass once.
- A RED commit that already passes the suite.
- Mocking the thing under test.
- A test that passes before the change.
