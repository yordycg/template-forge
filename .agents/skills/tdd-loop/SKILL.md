---
name: tdd-loop
description: Use when implementing a feature or fixing a bug in code that can be tested, to enforce a strict RED-GREEN-REFACTOR loop (failing test first, minimal code, refactor, commit). Do not use for documentation, configuration-only changes, one-off scripts, or exploratory spikes that will be thrown away.
scope: base
---
<!-- base-sync: 2026-12-28 (global base: modules/agents/files/skills/tdd-loop/SKILL.md) -->

# TDD loop

## Before the loop

- The project has a test runner and a green baseline. If the suite is red, stop and
  fix or quarantine first.
- You can run a single test file or test name fast.

## The loop: one behavior at a time

1. **RED**: write the smallest test that expresses the next behavior. Run it. It must
   fail, and fail for the right reason (assertion, not import or syntax).
2. **GREEN**: write the minimal production code that makes it pass. No extra features.
3. **REFACTOR**: improve names and structure with the test green. Re-run.
4. **COMMIT**: one atomic Conventional Commit with test and code together.
5. Repeat for the next behavior.

## Rules

- Never write production code before a failing test for it.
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
- Mocking the thing under test.
- A test that passes before the change.

## Forge overlay

- **Commit RED separately:** stage and commit only tests (or `RED_PATHS`) with
  `just red "<msg>"` (or `RED=1 git commit ...`). The hook rejects `src/` and
  a passing suite; never use `--no-verify`.
- **Commit GREEN:** commit minimal production code with
  `just commit "feat: ..."` (or `fix: ...`).
- Keep both commits (`test:` RED before `feat:`/`fix:` GREEN) in the PR as
  visible evidence; a squash on merge does not erase the PR history.
