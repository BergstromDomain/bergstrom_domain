# Intent: [short name of the work]

*One screen, not a second feature doc. It says what is being built right now and why, so every
new Claude Code session starts with it: the SessionStart hook (`.claude/hooks/session-context.sh`)
prints the first 60 lines of `docs/context-prompts/active/intent.md`. Replace the file when new
work starts; git keeps the history. Detail belongs in the Feature, Defect or App doc linked below.*

* **Updated:** [YYYY-MM-DD]
* **Plan doc:** [`docs/context-prompts/active/<doc>.md`]
* **Branch:** [feature/… once it exists]

## Goal
[One sentence: what will be true when this is done.]

## Why now
* [The reason this comes before other work: a deadline, a blocker, a user need.]

## In scope
* [What this piece of work changes.]

## Out of scope
* [What it deliberately leaves alone, so nobody drifts into it.]

## Done when
* [Testable: a spec passes, an eval scores N/M, a page shows X to persona Y.]

## Constraints
* **Permissions:** [Who may do what; point at the plan doc's PERMISSIONS matrix if there is one.]
* **Data:** [Migrations, classification, soft delete, imports, or "no data changes".]
* **Privacy:** [Anything private (docs/private/, personal data) or "none".]
