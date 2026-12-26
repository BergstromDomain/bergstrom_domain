# Intent: Core Snags group 10 (shared code and reference data)

* **Updated:** 2026-12-27
* **Plan doc:** `docs/context-prompts/archive/BergstromDomain_Change_Shared_Code_Group_10.md` (round 2 of `BergstromDomain_Core_Snags_Plan.md`)
* **Branch:** `feature/main-core-snags-shared-code` (merged PR #223, 2026-12-27)

## Goal
A name saved at the same moment as an identical one gets "has already been taken" instead of a 500; comments load their authors' images together; the migration's duplicate guard is specced (Snags #150, #170, #151).

## Why now
* Next group in Nik's round 2 order. A 500 on a normal admin save leaves the admin unsure what was saved.

## In scope
* A model concern overriding `save` that turns RecordNotUnique into `:taken` on the field (name, title, icon, code; slug → its source field), in a savepoint; in the seven reference-data models and Dossier::NamedReferenceData.
* `_comments_panel` preloads each author's profile image; eager-loading guards for Show Blog Post, Show Recipe and Show Snag.
* A spec for the case-insensitive index migration's duplicate check.

## Out of scope
* `save!` (imports, seeds) keeps raising. Other models' unique indexes.

## Done when
* The TEST DESIGN / Group 10 cases pass; local CI green; Snags #150, #151, #170 closed after the merge.

## Constraints
* **Permissions:** none change.
* **Data:** no migration.
* **Privacy:** none.
