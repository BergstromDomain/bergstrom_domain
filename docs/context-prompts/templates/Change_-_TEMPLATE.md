# CHANGE

* Title: [short — e.g. "Delete button also on the Recipes index"]
* App: [Event_Tracker | Blog_Posts | Recipes | Dossier | Photo_Album | Main | Claude]
* Source: [Nik | Review: <subagent>, PR #N | UAT round <app> N, item <ID>]
* Changes: [the plan doc and block, or PR #N, that built what this changes]
* Size: [Small: one commit | Medium: one PR | Large: plan it as a Feature instead]
* Status: [Proposed | Agreed | Done | Dropped]
* Done in: [PR #N]

A Change alters behaviour that was designed and built on purpose; nothing is broken (that's a
Defect). File it as `active/<Brand>_Change_<Name>.md`; when done, add `**Done YYYY-MM-DD (PR #N).**`
and move it to `archive/`.

---

## Today
* [What it does now, and why it was built that way, if the plan doc says]

## Wanted
* [What it should do instead, from the user's point of view]

## Why
* [The reason: what's awkward, slow, confusing or missing today]

## Review finding (Source: Review only)
* Reviewer, where (file:line as of SHA), rating, finding verbatim, why it wasn't done before the push.

## What it touches
* Code: [models, controllers, views, Stimulus]
* Permissions: [does any persona gain or lose an action? If so, the PERMISSIONS table below]
* Specs: [which existing specs change because the behaviour changes — say so, don't just make them pass]
* User Guide: [pages under `docs/user-guide/<app>/` that describe the old behaviour]
* Data: [does existing data need migrating?]

## PERMISSIONS (only if a persona's access changes)
| Action (controller#action) | Gary | Pat | Sue | Uno | Ulrika | Charlie (owner) | Chris | Curtis | Adam | Sam | Guard | Today |
|---|---|---|---|---|---|---|---|---|---|---|---|---|

## Test cases
* [Happy / Negative / Alternative / Edge, as test-case-design writes them]

## Open questions
1. [...]
