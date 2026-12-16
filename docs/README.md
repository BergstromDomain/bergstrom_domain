# docs/

Everything about bergstromdomain.com that isn't code. The repository is public: personal data goes
in `private/` (git-ignored), never anywhere else.

| Path | What it holds | In git |
|---|---|---|
| `AppStatusSummary.md` | Every app's state, as a snapshot | yes |
| `Claude_Tooling_Summary.md` | The Claude Code skills, subagents and hooks | yes |
| `ship-log.md` | One row per block shipped with ship-block | yes |
| `defect-log.md` | One row per defect, once fixed | yes |
| `UAT_Results.md` | Nik's manual-testing notes (input to uat-feedback) | no |
| `blog/` | The blog series posts; `blog/prompts/` has the prompt each post was written from | yes |
| `context-prompts/` | Plans: `templates/`, `future/`, `active/`, `archive/` (see its README) | yes |
| `design/landing-pages/` | Each app's landing image and the prompts that made them | yes |
| `design/personas/` | The test personas' portraits and their prompts | yes |
| `private/` | CV and career material, Dossier's organisation logos | **no** (ignored) |
| `reference-data/<app>/` | The CSVs and logos `reference:load` reads | yes |
| `test-data/images/<app>/<entity>/` | Images for test data and the guide's story world | yes |
| `test-results/` | UAT rounds per app, audits, rehearsals; `*/evidence/` is ignored | yes |
| `user-guide/<app>/` | The User Guide pages `guide_pages:load` reads | yes |

Specs may only read files that are in git.
