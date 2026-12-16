# Round file template

Copy this into `docs/test-results/<app>/round-N.md` and fill it in. Keep the user's own wording in the "Note" column (shortened if long, never reworded); put your reading of it in "Finding".

```markdown
# <App brand> — UAT round <N>

* Source: `<notes file path>` (lines <a>–<b>), tested <date if known> as <personas>
* Triaged: <YYYY-MM-DD>
* Branch: `fix/<app>-uat-round-<N>` (Phase 2)

## Summary

| Kind | Count |
|---|---|
| Bug | n |
| Polish | n |
| Change (this round / deferred) | n / n |
| Perf | n |
| Needs you | n |
| No action | n |

## Findings

| ID | Page | Persona | Note (user's words) | Kind | Sev. | Finding and code | Group | Status | Fixed in |
|---|---|---|---|---|---|---|---|---|---|
| CHR-R3-01 | Show Blog Post | Gary Guest | "Page Header - Change to left aligned" | Polish | | `.page-header` in `app/views/blog_posts/show.html.erb` is centred; use the left-aligned header from Dossier | 1 | Open | |
| CHR-R3-02 | Filter Blog Posts | Uno User | "Unknown field 'summary'…" | Bug | Minor | `Jql::Schema` has no `summary` field; … | 2 | Open | |
| CHR-R3-09 | Browse Blog Posts | Adam Admin | Bullet: USE BlogPost => [:likes] | Perf | | **CONFIRMED** (n-plus-one-hunter): query `app/controllers/blog_posts_controller.rb:<line>`; add `:likes` to its `includes`; guard: Happy Path › "Loads Browse Blog Posts without N+1 queries" | 3 | Open | |

Status: Open → Fixed / Deferred / Won't fix / Needs you / Passed / Blocked. A Perf row also carries the hunter's status (CONFIRMED, STALE, FALSE ALARM, NOT REPRODUCED, NOT PROVEN) in its Finding column.

## Questions

1. **CHR-R3-05** — <question>. *Default:* <recommended answer>.  
   *Answer:* <filled in Phase 2>

## Commit groups

1. `<App>: style: <description>` — CHR-R3-01, 03, 07
2. `<App>: fix: <description>` — CHR-R3-02 (regression spec: `spec/...`)
3. `<App>: perf: <description>` — CHR-R3-09, 10

## Needs you

* **MAIN-R1-06** Home page image and guide lines — new image and text from you.

## Proposed ToDo entries (deferred Changes)

* **CHR-R3-12** <one-paragraph description ready to paste into the planning doc>
```
