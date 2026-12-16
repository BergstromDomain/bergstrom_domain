# Intent: Step 3e, prove N+1 queries before fixing them

* **Updated:** 2026-12-16
* **Plan doc:** `docs/context-prompts/active/Step_3e_plan.md`
* **Branch:** `feature/bullet-report-mode` (PR A), then `feature/claude-n-plus-one-hunter` (PR B, stacked on A)

## Goal
A performance finding is proved, fixed and then guarded: an opt-in Bullet report mode for specs
(`BULLET_REPORT=tmp/<file>`), a read-only `n-plus-one-hunter` subagent that uat-feedback hands
its Bullet traces to, and a report-only go-live survey of the four started apps.

## Why now
* The site goes public in January; N+1 pages should be known before then.
* Due 27-Dec, after step 3d (done 2026-12-16).

## In scope
* PR A: report mode in `spec/support/bullet_helpers.rb` and its specs (done: 38ee77c).
* PR B: the agent, uat-feedback Phase 1/2 changes, 4 new eval cases + the 3 old ones, the survey
  saved to `docs/test-results/n-plus-one-survey-2026-12.md`, the Bullet to-do count in
  `BergstromDomain_ToDo.md`, `Claude_Tooling_Summary.md` (subagents 6 → 7), `Claude_Plan_Develop_Skills.md`.

## Out of scope
* Fixing app code: the survey only reports; its fixes join each app's Phase 1 in January.
* Turning on `Bullet.raise` for the whole suite; the hunter in ship-block; JS feature specs in report mode.

## Done when
* Old evals still 23/23 and the 4 new cases pass (the agent is tested from a new session).
* The hunter has surveyed Occasions, Chronicle, Cookbook and Dossier, one at a time.
* Both PRs merged: `Main: test:` for report mode, `Claude: <type>:` for the skill and agent.

## Constraints
* **Permissions:** the hunter is read-only (Bash, Read, Grep, Glob); it writes only under `tmp/n_plus_one/`.
* **Data:** no app code changes in this step. One spec run at a time (shared test DB).
* **Privacy:** none.
