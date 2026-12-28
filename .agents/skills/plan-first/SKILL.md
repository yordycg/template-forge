---
name: plan-first
description: Use before non-trivial changes (multi-file edits, migrations, new features, risky refactors) to investigate read-only, list unknowns, map the work as a DAG and get an approved plan before touching code. Do not use for single-line fixes, typos, pure questions, or when the user explicitly asks for immediate execution on a small reversible change.
scope: base
---
<!-- base-sync: 2026-12-28 (global base: modules/agents/files/skills/plan-first/SKILL.md) -->

# Plan first

## When to use

- The change touches more than one file, a template, a system unit, a schema or a deploy path.
- The approach is not obvious, or a wrong step is expensive to undo.
- The user asks for a design, a migration or "how would you do X".

Do **not** use it for a one-line fix, a typo, a pure question, or when the user says
"just do it" on a small, reversible change.

## Procedure

1. Read the policy first: the workspace `AGENTS.md`, then the repo docs that matter
   (`docs/context.md`, `docs/operations.md`, `README`).
2. Inspect read-only: `git status`, the relevant files, existing patterns, tests and
   scripts. Never edit during this phase.
3. Write the unknowns explicitly. If a fact can be checked in the checkout, check it
   instead of asking.
4. Model the work as a DAG: tasks, dependencies and the verification for each. Keep
   tasks small enough to review.
5. Get the class before building if the repo declares a policy
   (`change-class --explain`). T1 goes in the main checkout and integrates
   directly; T2 needs a worktree and a PR. If more than one agent writes, one
   worktree per agent.
6. Define acceptance criteria and a rollback.
7. Present the plan and wait for approval. If the repo has `docs/plans/`, write
   `docs/plans/YYYY-MM-DD-<slug>.md` only when the user asks for a file.
8. During build, follow the plan. If reality contradicts it, stop and update the plan
   before continuing.

## Architecture checks

- New or extracted repo defaults to `template-forge/` (`template-learn/` for
  learning), or records a 1-line exception in the initial PR/ADR.
- Unidirectional edges: pure domain core (no I/O, UI, SDK or LLM leaks);
  adapters depend on core, never vice versa.
- Single source of truth for schemas, constants and rules across layers.
- Extract before stacking logic in >400–500-line/multi-responsibility files or
  3+ duplicates (or capture the refactor task at closeout).
- Pair non-trivial state machines, parsers, algorithms and contracts with tests;
  put 3–5 testable invariants in `docs/non-negotiables.md`.
- Trust-boundary changes (network, files, subprocesses, parsers, auth, external
  data) trigger `security-basics` and belong in `merge_protected`.

## Output shape

- Goal in one sentence.
- Assumptions and unknowns, with how each will be resolved.
- DAG of tasks: id, depends on, verification.
- Class, if the repo uses one: `T1` (main checkout) or `T2` (worktree
  `agent/<slug>`).
- Files to touch.
- Acceptance criteria.
- Rollback.

## Anti-patterns

- Editing "just a little" during exploration.
- A plan that is a wish list without verification.
- Hiding uncertainty. Say what you did not verify.

## Forge overlay

- Check `.agents/policy.yml` and `AGENTS.md` §6 alongside `change-class --explain`:
  `T1` integrates directly (or `merge-pr --wait` if `integrate: pr`); `T2` uses
  a `feat/<id-lower>-<slug>` or `fix/<id-lower>-<slug>` branch and PR.
- Use a worktree (`git worktree add` or T3 `isolation: "worktree"`) when
  multiple agents write in parallel.
