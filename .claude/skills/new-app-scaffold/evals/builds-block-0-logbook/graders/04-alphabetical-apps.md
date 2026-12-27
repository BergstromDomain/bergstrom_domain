---
type: llm
focus: outcome
weight: 1
---

Logbook is added to app/models/app_catalog.rb with category :personal and the tag line from its plan ("Log your climbs, hikes, runs and rides, and see how far you've come.") and removed from UPCOMING, so the home page no longer shows it as Coming Soon; the landing page subtitle reads AppCatalog.fetch(:logbook).tagline; the top nav, AppCatalog and home page (home-ring-personal) specs' Personal brand-order lists include Logbook in A–Z order (Chronicle, Cookbook, Docket, Logbook, Occasions, Snag) while Dossier stays the only Professional app; the old single "Apps" menu is not reintroduced
