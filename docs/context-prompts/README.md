# context-prompts/

Plans for the site, from the first idea to "done".

## Folders
* `templates/`: one template per kind of document (below).
* `future/`: plans for apps and features not started yet. Same names as `active/`.
* `active/`: plans being worked on now. Flat, no subfolders.
* `archive/`: finished plans, kept for the reasons behind decisions and for the blog. **Historical:**
  the code is the truth, and Claude reads the archive only when asked to.

## Names in `future/` and `active/`
`<Scope>_<Kind>_<Name>.md`, e.g. `Occasions_Feature_Family.md`, `Claude_Plan_Develop_Skills.md`.
* **Scope:** `BergstromDomain` (site-wide), `Claude` (tooling), or the app's brand: `Occasions`,
  `Chronicle`, `Cookbook`, `Dossier`, `Docket`, `Gallery`, `Snag`, …
* **Kind:** `App`, `Feature`, `Change`, `Defect`, `ToDos`, `TestData`, `ReferenceData`, `Plan`, `Review`.
* An app's main plan is `<Brand>_App.md`. Kept as they are: `intent.md` (hook 6 reads it).

## Lifecycle
`future/` → `active/` when work starts (new-app-scaffold moves an app's doc at Block 0) → `archive/` when done.

| Kind | When it's done |
|---|---|
| App, Feature, Change, Plan | Add `**Done YYYY-MM-DD (PR #N).**` and move it to `archive/` |
| Defect | Add "Fixed in PR #N", add a row to `docs/defect-log.md`, then delete the file (git keeps it). A lesson worth keeping goes in the app's ToDos, a skill's lessons, or memory |
| ToDos | Never done: delete each line once it's fixed. Nik's own to-dos (`<Brand>_ToDos.md`, `BergstromDomain_ToDo.md`, `Claude_ToDos.md`). Since 2026-12-24 the review findings a skill leaves open go to Snag instead (`snag:report`, `.claude/skills/ship-block/references/report-to-snag.md`); fixing one marks its snag Done and adds a defect-log row |
| TestData, ReferenceData | Archive once the data is loaded |

## Templates
| Template | For |
|---|---|
| `App_-_TEMPLATE.md` | A new app (new-app-scaffold) |
| `Feature_-_TEMPLATE.md` | A new feature in an existing app (feature-plan) |
| `Change_-_TEMPLATE.md` | A change to behaviour that's already built: yours or a reviewer's |
| `Defect_-_TEMPLATE.md` | A defect from manual testing or from a subagent's review |
| `Test_Data_-_TEMPLATE.md` | CRUD test data for manual testing |
| `Reference_Data_-_TEMPLATE.md` | An app's reference data, loaded by `reference:load` |
| `Image_Prompt_-_TEMPLATE.md` | A generated image: landing page, persona portrait, placeholder |
| `Intent_-_TEMPLATE.md` | `active/intent.md`, the current goal |
| `Plan_-_TEMPLATE.md` | A tooling or cross-cutting step (like the Step 3x plans) |
| `Blog_Post_-_TEMPLATE.md` | The prompt for a blog-series post |
