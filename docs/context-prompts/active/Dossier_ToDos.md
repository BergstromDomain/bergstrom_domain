# Dossier ToDos: open follow-ups for the Dossier app

## Review findings not fixed: feature/dossier-remove-real-orgs (2026-12-20)
- [ ] MEDIUM lib/tasks/dossier.rake dossier:courses:apply (as of 9b0f341): when PROVIDERS names a folder, the message says "No course providers file at <path>" rather than that it is a folder; a relative PROVIDERS path is read from the shell's folder, not the app root. Fix: say "(it is a folder)" and mention the relative path rule in the task's desc. (silent-failure-hunter)
- [ ] MEDIUM lib/tasks/dossier.rake dossier:courses:apply (as of 9b0f341): a worktree has no docs/private/, so the task stops there unless PROVIDERS is set. Fix: the message could suggest PROVIDERS=<main checkout>/docs/private/seeds/course_providers.yml. (silent-failure-hunter)
- [ ] [4] The removed seed-format spec also checked unique names and a 40-240 character description; the new shape check only requires a list of entries with names. Fix: none needed unless the private file grows; the length rule was editorial. (pr-test-analyzer)
