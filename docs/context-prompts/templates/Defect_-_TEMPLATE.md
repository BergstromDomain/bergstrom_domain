# DEFECT

* Title: [short, specific — e.g. "Comment count wrong after deleting a reply"]
* App: [Event_Tracker | Blog_Posts | Recipes | Dossier | Photo_Album | Main | Claude]
* Source: [Manual testing | Review: <subagent>, PR #N | CI | User (later: the Snag app)]
* Found in: [commit SHA / PR # / branch, and environment — dev, CI, production]
* Severity: [Blocker | Major | Minor | Cosmetic]
* Status: [Open | Fixed | Won't fix]
* Fixed in: [commit SHA / PR #, once resolved]

File it as `active/<Brand>_Defect_<Name>.md` (or `BergstromDomain_Defect_<Name>.md`). Once it's fixed:
fill in Fixed in, add a row to `docs/defect-log.md`, then delete this file (git keeps it).

---

## Steps to reproduce
1. [As the persona: e.g. "As Uno User, ..."]
2. [...]
3. [...]

## Expected behaviour
* [...]

## Actual behaviour
* [...]

## Review finding (Source: Review only)
* Reviewer: [pr-test-analyzer | silent-failure-hunter | test-code-reviewer | persona-permission-auditor | import-verifier]
* Where: [file:line, as of commit SHA]
* Rating: [1–10, or CRITICAL / HIGH / MEDIUM, or BLOCKING / LISTED, as the reviewer gave it]
* Finding: [the reviewer's one line, verbatim]
* Why it wasn't fixed before the push: [below the blocking threshold / judged wrong / out of scope]

## Evidence
* [Screenshot / log excerpt / failing spec name, if any]

## Notes
* [Root cause, once known — link the fixing commit rather than duplicating the diff here]
* [Anything that should also get a regression spec]
* [A lesson worth keeping after the file is deleted: where it goes (the app's ToDos, a skill's lessons, memory)]
