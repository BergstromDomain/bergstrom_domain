# Intent: Step 3h, safe migrations and an evidence-based go-live check

* **Updated:** 2026-12-17
* **Plan doc:** `docs/context-prompts/active/Step_3h_plan.md`
* **Branch:** `feature/production-seeds-safety` (PR A), then `feature/claude-database-changes` (PR B)
  and `feature/claude-deploy-readiness` (PR C). If time runs short: A, C, B.

## Goal
A migration is checked by a second agent before it's pushed; "are we ready to go live?" gets an
answer with evidence; the known ways to damage production on day one are closed.

## Why now
* Nothing has run in production yet, and by reading, the first start would seed the test personas
  (P1). Go-live is planned for January.
* Due 29-Dec, before Nik's road trip.

## In scope
* PR A: production seeds create only the real admin (P1); `reference:load` F1, F2 (plus F4 and the
  app half of F5), spec-first.
* PR B: `database-changes` skill, read-only `migration-reviewer` subagent, ship-block step 4b calls
  it for `db/migrate/` or `db/structure.sql`; F5–F8 in `preflight.rb`; CLAUDE.md blog sentence;
  the User Guide line in ship-block.
* PR C: the readiness document rewritten as a checklist; `deploy-readiness` skill; one report-only
  run saved to `docs/test-results/deploy-readiness-<date>.md`.

## Out of scope
* P2–P5 (Solid databases, database host, SSL/hosts/mail host, uploads backup): January, with the
  hosting choice. The CI job that starts the production image: January's first CI/CD task.
* Deploying, or any production command. Hosting, domain, registry, email provider.
* The sign-in status check and the Occasions leaks (January to-dos).

## Done when
* Evals pass, each with a baseline run; the migration-reviewer tested from a new session.
* P1, F1 and F2 fixed with specs; the first readiness report saved; all three PRs merged.

## Constraints
* **Permissions:** never deploy or run a production command; no guard loosened; `migration-reviewer`
  is read-only. Production commands go in a runbook for Nik.
* **Data:** one spec run at a time (shared test DB). No `db:drop`/`db:reset`; no edits to
  `structure.sql` or a migration that has run.
* **Privacy:** the repo is public. Before go-live, listing open security gaps is acceptable; after
  go-live, unfixed security findings stay out of the repo.
