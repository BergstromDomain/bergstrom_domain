# Intent: Personal and Professional apps (two menus, light and dark)

* **Updated:** 2026-12-17
* **Plan doc:** `docs/context-prompts/active/Change_-_Personal_andProfessional_apps.md`
  (mockups: `docs/design/personal-professional/Personal_Professional_Mockups.html`)
* **Branch:** `feature/main-personal-professional-apps` (not created yet)

## Goal
Apps are split into Personal (light, Version D: daylight and dusk blue) and Professional (dark,
Version B: graphite and teal), with two top-bar menus that show each app's name and tag line.

## Why now
* Nik's request (2026-12-17): the site serves recruiters and friends/family, and new users don't
  know what Chronicle or Occasions are. The home page redesign (separate feature) builds on the split.

## In scope
* Block 1: `AppCatalog` (category, tag line = each landing page's subtitle, which then reads it
  back); "Personal Apps" and "Professional Apps" menus with two-line items; changed specs; Gary's guide chapter and screenshot.
* Block 2: hex colours → tokens; `<body data-theme>` from `@left_nav_section`; Personal D tokens in
  `:root`, Professional B in `[data-theme="professional"]`; print styles; guide screenshots.
* Block 3: Dossier image, Style 2 "Glass at night", from the doc's prompt (Nik generates it).
* Block 4: App and Image Prompt templates, new-app-scaffold skill/checker/eval, future app plans.

## Out of scope
* The home page redesign (`tmp/bergstrom_home_page.zip`), a user-chosen theme, web fonts, App
  Management in System Admin, moving Navigable/AppPermission onto `AppCatalog`.

## Done when
* Gary Guest sees Chronicle, Cookbook, Occasions under Personal Apps and Dossier under Professional
  Apps, each with its tag line (top_nav_spec).
* Every Dossier page renders `data-theme="professional"`, every other page `personal` (request spec).
* All CI green; Nik has checked every Dossier page in `bin/dev` for anything still light.

## Constraints
* **Permissions:** no persona's access changes; both menus visible to everyone, as today.
* **Data:** no data changes, no migration; category lives in code (Q-D1).
* **Privacy:** none.
