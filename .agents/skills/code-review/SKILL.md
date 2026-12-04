---
name: code-review
description: Use before requesting a merge or when the user asks for a review, to audit a diff against its plan and report blockers, majors and minors with evidence. Do not use to rewrite the code unless the user asks for fixes after the review is delivered, and do not use it to review your own diff.
scope: base
---

# Code review

## Inputs

- The diff: `git diff <base>...HEAD` (or the PR diff).
- The plan or spec it implements.
- The commands the author ran and the proof attached to the PR.

## Procedure

1. Read the plan and the diff. Do not edit while reviewing. Never review a diff
   you wrote: builder ≠ reviewer.
2. Run the tests and linters the project defines. Reproduce the claimed proof:
   the original failure, the fix and the same reproduction passing.
3. Check, in this order:
   - **Correctness**: does it do what the plan says? edge cases, error paths.
   - **Security**: secrets, injection, path traversal, unsafe defaults, permissions.
     If the diff touches auth, input, secrets, dependencies or agent tools, load
     `security-basics`; for a secret lifecycle, load `secrets-hygiene`.
   - **Tests**: do they fail without the change? are they deterministic?
   - **Proof**: did the author run the affected app or flow, not only the tests,
     and attach the output? Missing proof is a blocker.
   - **Scope**: unrelated changes, dead code, TODOs left behind.
   - **Operability**: logs, rollback, migrations, idempotency.
   - **Readability**: names, duplication, comments that lie.
4. Report findings with `file:line`, severity and a concrete fix.

## Review budget

- **3 rounds** per change; **5** only when it touches security, data,
  authentication or a non-negotiable. Nits do not open another round.
- **No nested reviewers**: the reviewer audits the diff; it does not delegate
  the review.
- Each round ends with a verdict: approve / approve with nits / request changes.
  When the budget is spent without a verdict, stop and escalate to the human.
- **Written dismissals**: dropping a finding requires a reply explaining why
  (false positive, out of scope, accepted decision). Silence keeps it open.

## Severity

- **BLOCKER**: wrong behavior, security issue, data loss, broken build, missing
  proof.
- **MAJOR**: missing tests, unhandled error, scope creep that hides risk.
- **MINOR**: clarity, naming, duplication.
- **NIT**: style. Skip it when a formatter owns the rule.

## Output

- Verdict: approve / approve with nits / request changes.
- Findings grouped by severity, each with evidence and the fix.
- What you verified (commands) and what you did not.
- Last line: `Reviewed by <model>, N rounds, <verdict>`.

## Rules

- No praise and no summary of the diff; the author knows what they wrote.
- Do not request changes you would not defend.
- If the diff is too large to review well, say so and ask to split it.
- Never merge. The human authorizes the merge; the agent may run `merge-pr`
  only with that authorization.
