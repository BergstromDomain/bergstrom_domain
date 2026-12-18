# Intent: Home page redesign (logo, tab icon, app cards, 3D carousel)

* **Updated:** 2026-12-18
* **Plan doc:** `docs/context-prompts/active/BergstromDomain_Feature_Home_Page.md`
  (mockup: `docs/design/home-page/Home_Page_Mockup.html`)
* **Branch:** Block 1 merged PR #178; Docket and Snag Block 0 PRs #179, #180; Block 2 on
  `feature/main-professional-coming-soon` (2026-12-19)

## Goal
The home page introduces Nik and every app in the Personal and Professional styles, the top bar's Home
link is the Mountain Stream logo, and the browser tab shows it too.

## Why now
* Nik's redesign (`tmp/bergstrom_home_page.zip`) was waiting for the Personal and Professional split
  (PRs #175–#177); today's tab icon is a placeholder red circle.

## In scope
* Block 1: Mountain Stream logo (Swedish colours) as the Home link, logo only; tab icon.
* Block 2: `AppCatalog::UPCOMING` (planned Personal and Professional apps) with a rule spec; 960×540 app thumbnails.
* Block 3: the new home page: hero, dark Professional band, 3D carousel (Q-B10), Join band; Gary's guide.

## Out of scope
* Phone home-screen icon, web app manifest, reading plan docs at runtime, any app's own pages.

## Done when
* Every page's top bar shows the logo linking to `/` with `aria-label="Home"`, and `<head>` links the new
  icon (top nav and request specs).
* Gary sees every built app with its tag line, and the Coming Soon apps from `AppCatalog::UPCOMING` (home spec).
* All CI green; Nik has checked the page at desktop and phone width, signed in and out.

## Constraints
* **Permissions:** none change; `pages#home` stays public.
* **Data:** no data changes, no migration.
* **Privacy:** Nik's own photos (climbing, portrait) go on a public page by his choice.
