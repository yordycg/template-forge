---
name: git-pr
description: Use when a T2 change is ready to publish, to create a branch with Conventional Commits, push it and open a pull request without merging. Do not use for T1 (those integrate directly), to merge, force-push, rewrite shared history, or push to the base branch.
scope: base
---

# Git PR

## Preflight

- `git status --short --branch`, `git diff --stat`, and the current base branch.
- **Class first:** `change-class --explain`. If it says T1, this skill does
  not apply: integrate directly per `docs/merge-policy.md`. Only T2 opens a PR.
- **Work mode.** `git rev-parse --absolute-git-dir` vs
  `git rev-parse --path-format=absolute --git-common-dir`: equal means the main
  checkout, and T2 is not allowed there. Create one with `worktree-new <slug>`
  (`docs/worktrees.md`). More than one writer → one worktree each.
- The repo's checks: `pre-commit run --files ...`, `just`, the CI config, and
  the `merge_checks` declared in `.agents/policy.yml`.

## Review and proof

- **Builder ≠ reviewer:** the author does not review their own diff. Request a
  fresh-context review; it has 3 rounds (5 if the change touches security or
  data) and reports a verdict.
- **Proof:** reproduce the failure, apply the fix and show the same
  reproduction passing. Run the affected app or flow, not only the tests.
- Attach the evidence in the PR. Missing proof is a blocker.
- Add the disclosure line: `Reviewed by <model>, N rounds, <verdict>`. If there
  was no independent review: `Reviewed by none (solo <model>)`.

## Flow

1. **Branch**: `<type>/<short-slug>` (`feat`, `fix`, `docs`, `chore`, `refactor`, `ci`).
2. **Commits**: English, Conventional Commits, atomic. The body explains *why*.
3. **Push**: `git push -u origin HEAD`.
4. **PR**: title in conventional form; body with What / Why / Verification / Rollback /
   Notes. Verification carries the proof and the commands run. If the repo uses
   change classes, add `Class: ...`. Keep it short and factual.
5. **CI**: wait for it. Fix by adding commits; never force-push a shared branch.
6. **Merge**: only the human authorizes it. The agent may execute `merge-pr`
   (or `CONFIRM=merge just merge`, which wraps it) after that authorization.
   Never merge by hand or with a raw `gh` merge command, never `--no-verify`.
7. **Handoff**: leave the checkout on the base branch and up to date
   (`git switch <base> && git pull --ff-only`). Report the class (if any), branch,
   PR and current checkout.
   If there are uncommitted changes or the user will keep iterating, say so and
   do not switch.

## If something fails

- **Permission denied**: stop, keep the branch, report. Do not bypass hooks.
- **Conflicts**: rebase on the base only if the branch is yours and not shared;
  otherwise merge.
- **CI red**: read the log, fix, push.

## After merge

- On each environment, update the checkout and verify the applied state.
- Leave the checkout on the base branch afterwards (see Handoff).

## Never

- Secrets, tokens, `.env` or private keys in the diff.
- Direct pushes to the base branch when the repo guards it.
- Squashing or rewriting someone else's branch.
