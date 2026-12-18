# App Status Summary

Snapshot of every bergstromdomain.com app, as of **2026-12-15**. Percentages come from the apps'
plan documents. Cookbook and Dossier have numbered development blocks, so their figure is blocks
done ÷ blocks planned. Occasions and Chronicle were built before the block format and have no block
list, so their figure is an estimate: the original requirements met, less what their open ToDo lists
and feature docs still ask for.

## 1. Built apps

| App (technical name) | Complete | What it does | Basis | Still open |
|---|---|---|---|---|
| **Chronicle** (`Blog_Posts`) | ~90% | A personal blog and knowledge collection: write posts in Markdown or the formatted editor, keep them as drafts or publish them, share authorship with co-authors, browse by Category › Subject › Topic, filter and search, react to and comment on posts, download posts (CSV/PDF) and import them. | Estimate. Every requirement in `archive/App_-_Blog_Posts.md` is met except the content types videos, tables and embedded documents. | Videos, tables, maths and file attachments in post bodies; 7 items in `Chronicle_ToDos.md` (e.g. "Smiles" → "Reactions" in Filter, co-authored posts missing from My Posts, editing a published post turns it back into a draft). |
| **Cookbook** (`Recipes`) | ~87% (13 of 15) | A personal recipe collection: write and publish recipes with ingredient sections, servings, cook time, one or two Cuisines and Food Types and a Language; browse and filter, find recipes by ingredients, react and comment, download recipes (CSV/PDF), and manage the reference data. | Blocks 0–12 done (2026-10-11 to 2026-10-13) in `archive/Cookbook_App.md`, plus 2 items left open. | Import Recipes (deferred: a recipe's ingredient sections don't fit one CSV row); link each Cuisine/Food Type page to its Browse leaf. |
| **Dossier** (`Dossier`) | ~73% (11 of 15); Phase 1 100% | A CV master-data app and the single source of truth for a career: Profile, Organisations, Engagements and Assignments with Tech Stack, STAR Achievements in several voices, Skills with computed years, Credentials, Training, Contributions, Soft Skills, a Timeline with gaps, experience stats, CV Variants and Word/PDF export, plus private Colleagues, Vendors, Customers and Staff. | `active/Dossier_App.md`: Blocks 0, 1, 2, 3, 4, 4.5, 5, 6, 7, 8 and 12 done. Phase 1 parked on 2026-12-13 with no code work left. | Phase 2: Block 9 (upload a CV template), 9b (extra styles), 10 (LinkedIn view), 11 (public portfolio page). Your data work (STAR review, clean-up) and the move to production are on hold. |
| **Occasions** (`Event_Tracker`) | ~85% | A personal event tracker for birthdays, anniversaries and milestones: People and Events (yearless dates allowed) with Event Types, visibility per record (Restricted / Contacts / Unrestricted), contacts, A–Ö browse with Swedish letters, filter, muting event types, settings, and CSV import/export. | Estimate. The core app has been in use since the start; no block plan exists. | 2 privacy leaks and 4 date/import/filter bugs in `Occasions_ToDos.md`; Family feature (`Occasions_Feature_Family.md`, still an empty template); address fields on Person and "how you know this Person" from Dossier (`BergstromDomain_ToDo.md`). |

Reserved but not built: `Photo_Album` exists only as an `app_name` enum value (probably Gallery's
technical name).

## 2. Apps not yet started

None of these has code yet. "Plan doc" shows how far each `docs/context-prompts/future/<Name>_App.md`
has got.

| App | What it's supposed to do | Plan doc |
|---|---|---|
| **Docket** | Personal ToDo and task management: one or more ToDo lists with shared owners, items with status and due dates, categories set by Admins (like Event Types), filtering by owner, category and date. | `active/`: Block 0 (scaffold and public landing page) done, PR #179 (2026-12-19); Block 1 next |
| **Gallery** | A personal database for photographs and videos: uploads from camera and phone, albums, places, people and activities. Likely the largest personal app. | `future/`: draft (2026-12-16): description, permissions, data model and blocks sketched, 7 open questions |
| **Snag** | Defect reports from the site's users, triaged by admins and linked to the PR that fixes them; later also manual-testing and review findings. | `active/`: Block 0 (scaffold and public landing page) done, PR #180 (2026-12-19); Block 1 next |
| **Logbook** | Sport and activity tracking: a personal log of climbing, hiking, running, cycling, skiing, snowboarding and other activities. | `future/`: starter plan from the App template (2026-12-18): Category, Tag line, image, first sketch |
| **Meeple** | Board games: the games you own, have played and rated. | `future/`: starter plan from the App template (2026-12-18): Category, Tag line, image, first sketch |
| **Relay** | A social media aggregator that collects posts from several platforms into one organised stream. | `future/`: starter plan from the App template (2026-12-18): Category, Tag line, image, first sketch |
| **Songbook** | Songs and lyrics: Swedish student songs, traditional and drinking songs, shared among friends. | `future/`: starter plan from the App template (2026-12-18): Category, Tag line, image, first sketch |
| **Tasting** | Tasting notes and reviews: beer, wine, cheese, coffee, chocolate, tea and food. | `future/`: starter plan from the App template (2026-12-18): Category, Tag line, image, first sketch |
| **Verse** | A personal collection of poems and poetry. | `future/`: starter plan from the App template (2026-12-18): Category, Tag line, image, first sketch |
| **Voyage** | Trip planning and a travel companion: route, destinations, documents, packing. | `future/`: starter plan from the App template (2026-12-18): Category, Tag line, image, first sketch |
| **AI Evaluation** (Professional) | Evaluating LLM and AI systems: eval datasets, metrics, thresholds that gate releases, red-teaming and monitoring. | `future/`: Professional starter plan (2026-12-19): Category, Tag line, image prompt (image to come), first sketch |
| **AI-Assisted Testing** (Professional) | AI agents in test delivery: a library of testing skills and prompts, an adoption playbook, measured pilots. | `future/`: Professional starter plan (2026-12-19): Category, Tag line, image prompt (image to come), first sketch |
| **Agentic Engineering** (Professional) | MCP servers and clients, agent frameworks, and a review checklist for AI-generated code. | `future/`: Professional starter plan (2026-12-19): Category, Tag line, image prompt (image to come), first sketch |
| **Continuous Quality** (Professional) | Test automation in CI/CD: each app's pipeline, quality gates, badges and trends. | `future/`: Professional starter plan (2026-12-19): Category, Tag line, image prompt (image to come), first sketch |
| **AI Governance** (Professional) | Responsible AI in testing: a guardrails policy, framework mappings (NIST AI RMF, ISO/IEC 42001, OWASP LLM), AI-adjusted estimates. | `future/`: Professional starter plan (2026-12-19): Category, Tag line, image prompt (image to come), first sketch |

**Ideas without a plan doc yet** (they appear only in `App_Landing_Page_Prompts.md`):

| App | What it's supposed to do |
|---|---|
| **Reel** | Movies and TV series: a watchlist, discovering titles, which streaming services carry them, details and ratings from sources such as IMDb. |
| **Cellar** | A wine cellar inventory that scales from one shelf to several rooms of units, fridges and shelves (name still to choose). |
| **Gearbook** | Sports equipment inventory: brands and models, purchase history, prices, age, personal ratings and recommendations (name marked TBD). |
