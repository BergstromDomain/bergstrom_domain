# Reference Data for PROD Deployment

This is the master list of "reference data" (the catalog-style records every app needs before
real content can be created against it — Event Types, Blog Categories, Social Media Platforms,
and future apps' equivalents like Cookbook's Cuisines/Food Types) that will need to exist in
PROD once BergstromDomain is deployed there.

**How this is meant to be used:**
* **During development**: you maintain this folder directly, editing/adding rows as reference
  data changes in dev — it doesn't need to be regenerated from the database each time.
* **At PROD deployment**: load this folder with the `reference:load` rake task, following the
  data-import skill (`.claude/skills/data-import/`): back up, dry run, have the import-verifier
  check the plan, OK each app, apply, verify. The task finds or creates each row by its name
  (Locations by city and country, ignoring case and surrounding spaces). It never updates or
  deletes, and lists any difference from an existing record as drift. It refuses a row the model
  rejects, naming the file and line:

  ```bash
  DRY_RUN=1 OUT=tmp/imports/<name>/plan.json bin/rails 'reference:load[all,ADMIN_EMAIL]'   # plan only
  OUT=tmp/imports/<name>/log.json bin/rails 'reference:load[cookbook,ADMIN_EMAIL]'         # one app
  ```

  `APP` is `chronicle`, `cookbook`, `dossier`, `occasions` or `all`. `ADMIN_EMAIL` must belong
  to an active admin or system admin. `DIR=` reads a copy of this folder, such as the import's
  `source/`. The logic and its specs are in `ReferenceDataLoader`
  (`app/services/reference_data_loader.rb`); a rehearsal is recorded in
  `docs/test-results/reference-load-<date>.md`.
* **After that PROD deployment step is done**: this folder stays, since `reference:load` reads it.
  It holds only reference data: each app's landing image is in `docs/design/landing-pages/`, and
  Dossier's organisation logos are in the git-ignored `docs/private/Dossier/logos/`.

## Format: one CSV per reference-data type, grouped by app

```
docs/reference-data/
├── README.md                              (this file)
├── occasions/
│   ├── event_types.csv
│   ├── social_media_platforms.csv
│   └── logos/                             (actual logo image files, referenced by
│                                            filename from social_media_platforms.csv's
│                                            "Logo Filename" column)
├── chronicle/
│   └── blog_categories.csv
├── cookbook/
│   ├── cuisines.csv
│   ├── food_types.csv
│   └── languages.csv
└── dossier/
    ├── credential_types.csv               (Sort Order → position; Training Yes/No)
    ├── employment_types.csv               (Permanent / Personal / Career Break Yes/No)
    ├── industries.csv
    ├── locations.csv                      (City + Country identify a Location)
    └── roles.csv
```

Yes/No columns load as true/false, and a blank cell loads as nothing (nil).

Each CSV opens directly in Excel/Numbers/Google Sheets/LibreOffice — no conversion needed, and
edits stay diffable in git (plain text), unlike a binary `.xlsx`/`.ods` workbook.

### Why this instead of the side-by-side single-sheet layout (Chronicle | Occasions | ... blocks)

Two real problems with putting every type side-by-side as columns in one sheet, not just a
style preference:

1. **Row counts differ a lot, and will differ more.** Today: Event Types (7 rows), Social Media
   Platforms (11), Blog Categories (25). Cookbook's Cuisines (30+) and Food Types (20+) will make
   this worse — a side-by-side layout forces every block's height to match the *tallest* block,
   leaving large ragged gaps under the shorter ones, and the gaps shift every time any one type's
   row count changes.
2. **The types don't actually share the same columns.** Blog Categories/Event Types are
   Name/Icon/Description, but Social Media Platforms is Name/**URL**/**Logo** (an uploaded image,
   not a Lucide icon name — it can't even be represented as a single spreadsheet cell, which is
   why logos live as real files in `occasions/logos/`, not inline data). A uniform 3-column
   block per type doesn't fit Social Media Platforms today, and there's no guarantee it'll fit
   whatever columns Cookbook's Cuisines/Food Types end up needing either.

One file per type sidesteps both: each grows downward independently regardless of row count, and
each can have exactly the columns that type actually needs.

**Adding a new reference-data type** (e.g. Cookbook's Cuisines): add a new CSV under that app's
subfolder (creating the subfolder if it's the app's first), header row = whatever columns that
type's model actually has (check the model, don't assume Name/Icon/Description — Social Media
Platform already breaks that assumption).

**Adding a new app**: add a new subfolder named after the app's brand (`cookbook/`, matching
`occasions/`/`chronicle/`), containing one CSV per reference-data type that app introduces.

## Current contents (extracted from dev, 2026-09-22)

| App | Type | File | Rows |
|---|---|---|---|
| Occasions | Event Types | `occasions/event_types.csv` | 7 |
| Occasions | Social Media Platforms | `occasions/social_media_platforms.csv` | 11 (+ 11 logo files) |
| Chronicle | Blog Categories | `chronicle/blog_categories.csv` | 25 |
| Cookbook | Cuisines | `cookbook/cuisines.csv` | 18 |
| Cookbook | Food Types | `cookbook/food_types.csv` | 14 |
| Cookbook | Languages | `cookbook/languages.csv` | 5 |
| Dossier | Credential Types | `dossier/credential_types.csv` | 6 |
| Dossier | Employment Types | `dossier/employment_types.csv` | 6 |
| Dossier | Industries | `dossier/industries.csv` | 4 |
| Dossier | Locations | `dossier/locations.csv` | 3 |
| Dossier | Roles | `dossier/roles.csv` | 9 |

108 rows in all.

The Cookbook rows were added 2026-10-11 and are also seeded by `db/seeds/cookbook.rb` (which
can be run on its own with `bin/rails runner db/seeds/cookbook.rb`). Keep the two in step when
editing either.

**Worth a look before PROD**: every Blog Category's description is the same templated
`"Posts about <Name>"` — accurate today, but you may want real copy per category before this
list is actually used to seed PROD. Nothing else looked like a placeholder.
