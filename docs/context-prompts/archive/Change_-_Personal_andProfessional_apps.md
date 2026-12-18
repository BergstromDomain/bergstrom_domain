# CHANGE

* Title: Personal and Professional apps: two menus, two looks (light and dark)
* App: Main
* Source: Nik
* Changes: the Apps menu built per app in each app's Block 0 (`app/views/layouts/_top_nav.html.erb:7-15`,
  last changed in aa3ce5d) and the single site palette in `app/assets/stylesheets/application.css:46-158`
  ("2. Design tokens")
* Size: Large: three PRs (see Blocks). Kept as a Change because it is filed under this name; it could
  equally be a Feature
* Status: Done
* Done in: PR #175 (Block 1), PR #176 (Block 2), PR #177 (Blocks 3 and 4)

A Change alters behaviour that was designed and built on purpose; nothing is broken (that's a
Defect). When done, add `**Done YYYY-MM-DD (PR #N).**` and move it to `archive/`.

> **How to answer:** write a letter or a word on each `A:` line under OPEN QUESTIONS. A blank `A:`
> means "take the default". ⭐ questions block the first block.
>
> **Mockups:** `docs/design/personal-professional/Personal_Professional_Mockups.html` (open it in a
> browser; no internet needed). Version A and Version B, each with Personal and Professional side by
> side, and the two Dossier image styles.

---

## Nik's request (verbatim, kept)

### Overview
* I want to split my apps into two categories; Personal and Professional
* There should be a clear visual difference between the two in terms of fonts and colour but similar layouts
  * Professional: Dark mode
  * Personal: Light mode

### Details
* Of the existing apps, only Dossier is classified as Professional, the others are Personal
* The "Top nav >> Apps" should be split into:
  * "Top nav >> Personal Apps"
  * "Top nav >> Professional Apps"
* Template(s) should include Personal or Professional
* Existing "new app plans" should also be updated
* The file @tmp/bergstrom_home_page.zip includes suggestions for my updated landing page (this will be a separate feature)
  * Neither of the color schemes are set in stone but a first draft
* Since the apps menues are changing I might as well add another change. New users will not know what Chronicle and Occasions apps are
  * [App-1 name] bold font
    [App-1 tag line] italic, smaller font
  * [App-2 name] bold font
    [App-2 tag line] italic, smaller font

### Task
* Use @docs/context-prompts/template/Change_-_TEMPLATE.md
* Ask questions if/when needed to create and fill out @docs/context-prompts/active/Change_-_Personal_andProfessional_apps.md
* Create two mockup versions with Personal and Professional side by side
  * Include; background color, font and font color, button colors and other layout styles you see fit
  * For Dossier, suggest two differents style for the landing page image and create prompts for image generation
* Once I have decided on one of them implement the changes

---

## Today
* **One Apps menu.** `app/views/layouts/_top_nav.html.erb:7-15` renders `layouts/_dropdown` with four
  hard-coded items, alphabetical: Chronicle, Cookbook, Dossier, Occasions. Labels only, no description.
  Alphabetical order is a rule from new-app-scaffold (`.claude/skills/new-app-scaffold/SKILL.md:117`)
  and is checked by `scripts/check_scaffold.rb:112-116`, which parses the `label: "Apps"` block.
* **The dropdown partial** (`app/views/layouts/_dropdown.html.erb:11-18`) renders one `link_to label`
  per item; it has no room for a second line.
* **One look for the whole site.** A single `:root` in `application.css:46-158`: dark top bar and
  footer (`--color-nav-bg #1a1a2e`), warm off-white content (`--color-bg #faf8f5`), terracotta accent
  (`--color-accent #b07d56`), system fonts (`--font-family-ui`). About 20 colours are still written as
  hex values outside `:root` (`awk 'NR>200' … | grep -c '#…'`), so a second theme has to turn those
  into tokens first.
* **The app a page belongs to is already known.** `Navigable#left_nav_section_for`
  (`app/controllers/concerns/navigable.rb:30-48`) maps every controller to `:event_tracker`,
  `:blog_posts`, `:recipes`, `:dossier`, `:settings` or `:guide_pages`, stored in `@left_nav_section`.
  The `<body>` in `app/views/layouts/application.html.erb:15` has no class or data attribute.
* **Tag lines exist, but only on the landing pages:** `page-header__subtitle` in
  `app/views/pages/{chronicle,cookbook,dossier,event_tracker}.html.erb:5-7`.
* **Templates:** `docs/context-prompts/templates/App_-_TEMPLATE.md:3` says "added to 'TopNav >> Apps',
  sorted alphabetically". `Image_Prompt_-_TEMPLATE.md` (STYLE) assumes the warm off-white palette.
  The future app plans (`future/Docket_App.md`, `future/Gallery_App.md`, `future/Snag_App.md`) have no
  category. `Snag_App.md:53` asks "Is it its own app in the Apps menu…".
* **Home page draft (separate feature, not applied):** `tmp/bergstrom_home_page.zip` already splits the
  apps into Professional (marine `#0b3160`) and Personal (light yellow) bands, with a second list of
  apps and summaries in its own `HomeHelper` (`files/app/helpers/home_helper.rb`).

## Wanted
* **Two menus** in the top bar, in this order: **Personal Apps** (Chronicle, Cookbook, Occasions) and
  **Professional Apps** (Dossier). Each still alphabetical.
* **Each menu item has two lines:** the app's name in **bold**, and its tag line in *italics*, smaller,
  underneath (see the mockups). The tag line is the subtitle on each app's landing page (Q-B4):

  | App | Category | Tag line (= landing page subtitle) |
  |---|---|---|
  | Chronicle | Personal | Write, publish, and share blog posts. (`pages/chronicle.html.erb:6`) |
  | Cookbook | Personal | Collect, cook, and share your favourite recipes. (`pages/cookbook.html.erb:6`) |
  | Occasions | Personal | Track people, events, and the connections between them. (`pages/event_tracker.html.erb:6`) |
  | Dossier | Professional | Your whole career in one place, ready for any CV. (`pages/dossier.html.erb:6`) |

* **Two looks, one layout.** Every page of a Professional app (all of `/dossier/...` and the Dossier
  landing page) is in dark mode; every page of a Personal app is in light mode. Same top bar, left
  nav, page sizing, buttons and cards; different colours and fonts. Which colours and fonts: Version A
  or Version B of the mockups (Q-B1).
* **Dossier gets a new landing page image** that belongs on a dark page (two styles below, Q-B8).
* **Templates and plans say which category an app is in**, and new-app-scaffold puts a new app in
  the right menu.

## Why
* The site serves two audiences: recruiters and clients (Dossier, and the planned professional
  portfolio) and friends and family (everything else). Each should see at a glance which part they
  are in.
* New users don't know what "Chronicle" or "Occasions" are; the tag line tells them before they click.

## Design
* **Proposal: one list of apps** (`AppCatalog`, a plain Ruby constant, e.g. `app/models/app_catalog.rb`
  with `Data.define(:key, :brand, :path_helper, :category, :tagline)`), used by the top bar now and by
  the home page feature later (it replaces the draft's second list in `HomeHelper`). Today the apps
  are listed separately in the top bar, `Navigable`, `AppPermission`'s enum and the landing pages;
  this Change only moves the top bar onto the list. See Q-D1.
* **Proposal: the theme follows the page's app.** A helper (`app_theme`) turns `@left_nav_section`
  into `"professional"` or `"personal"`, and the layout writes `<body data-theme="…">`. CSS keeps one
  `:root` (the Personal tokens) plus one `[data-theme="professional"] { … }` block that overrides the
  colour and font tokens. No second stylesheet (rails-conventions: `application.css` only).
* **Pages outside any app** (Home, About, Contact, User Guide, User Settings, System Admin, Sign In,
  Sign Up) use Personal unless Q-B3 says otherwise.
* **Fonts:** system fonts only (each version names a font stack the browser already has; Version B
  uses IBM Plex Sans only where the computer has it). Self-hosting a web font is Q-B12.
* **Printing:** Proposal: `@media print` uses the light tokens, so a printed Dossier page isn't
  white-on-navy. The Word/PDF CV export doesn't use `application.css` and doesn't change.
* **Accessibility:** both versions were checked for contrast (WCAG AA, 4.5:1 for text). The lowest
  pairs are about 4.9:1. While checking, today's terracotta button (`#faf8f5` on `#b07d56`) came out
  at **3.35:1**, below AA; Version B darkens it to `#9a5f3a` (5.2:1), Version A replaces it.
  Focus outlines use a colour that shows on both backgrounds.
* **Mobile:** below 48rem the two menu labels shorten to "Personal" and "Professional" and the tag
  lines are hidden, leaving only the app names (Q-B9).
* **Menu shape:** the two-line items are a new `layouts/_app_menu.html.erb` (or an option on
  `_dropdown`); `Info`, `System Admin` and the user menu stay one-line.

### Decided (Nik, 2026-12-17)
* **Professional = Version B** (graphite `#111418`, teal `#3fb8af`, IBM Plex Sans if installed,
  monospaced dates, teal bar on the current left-nav link). Locked.
* **Dossier landing image = Style 2, Glass at night.** Locked.
* **Personal = Version D, Daylight and dusk blue** (bright off-white `#f7f8fa`, dusk blue `#3a5a8c`,
  rounded headings, pill buttons, top bar `#1f2a3a`). Locked. Version A was too colourful; Version
  B's Personal half kept the terracotta Nik wants gone; C was the other new option. Q-B1.
* The remaining questions were left blank: defaults taken (2026-12-17).

### The Personal options (details in the mockups)

| | Version B (Personal) | Version C — Linen and sage | Version D — Daylight and dusk blue |
|---|---|---|---|
| Background / text | warm off-white `#faf8f5` / `#2c2825` | linen `#f6f5f1` / `#262a2e` | bright off-white `#f7f8fa` / `#1f2733` |
| Accent (primary button, links) | terracotta `#9a5f3a` | muted sage `#3d6b55` | dusk blue `#3a5a8c` |
| Secondary button | sand `#ebe5dc` | pale sage-grey `#e6eae4` | pale blue-grey `#e8edf4` |
| Headings | rounded (ui-rounded, Nunito) | book serif (Iowan Old Style, Palatino, Georgia) | rounded (ui-rounded, Nunito) |
| Buttons / cards | 8px corners / 14px | 6px corners / 10px | pill-shaped / 14px |
| Left nav | light sand | pale linen, sage for the current link | pale blue, blue for the current link |
| Top bar | slate `#2d3a4a` (today) | charcoal `#2b2f33` | deep blue-grey `#1f2a3a` |
| Character | today's site, warm | calm, natural, "printed book"; furthest from Professional | airy and friendly; cooler, closer in feel to Professional |
| Lowest text contrast | 4.9:1 | 5.6:1 | 5.6:1 |

All three meet WCAG AA for text. Version A (Nordic: marine and gold) is still in the mockups, greyed
out, for reference.

### Version A and B as first drawn (kept for the record)

| | Version A — Nordic: marine and gold | Version B — Paper and graphite |
|---|---|---|
| Personal background / text | cream `#fffbef` / ink blue `#1d2b44` | today's off-white `#faf8f5` / `#2c2825` |
| Personal buttons | marine `#0b3160` primary, yellow `#fecc02` secondary, pill-shaped | terracotta `#9a5f3a` (darkened), sand secondary, 8px corners |
| Personal headings | serif (Charter, Georgia) | rounded (ui-rounded, Nunito) |
| Personal left nav | pale yellow, marine for the current link | light sand |
| Professional background / text | navy `#07182f` / `#e6edf6` | graphite `#111418` / `#e7e9ec` |
| Professional buttons | gold `#fecc02` with marine text, 6px corners | teal `#3fb8af` with near-black text, 4px corners |
| Professional headings | system sans, bold | IBM Plex Sans (if installed), semibold |
| Professional details | dates in a monospaced font, gold left-nav highlight | dates monospaced, teal bar on the current left-nav link |
| How much changes for Personal apps | a lot: new colours everywhere | very little |
| Fits the home page draft | yes (same marine and yellow) | partly; the draft's colours would change too |

### Dossier landing page image

Today's `app/assets/images/dossier-hero.png` is drawn on a warm off-white background. On a navy or
graphite page it looks pasted in. Two styles (sketched in the mockups). Each prompt follows the
existing Dossier prompt in `docs/design/landing-pages/App_Landing_Page_Prompts.md:122-136`, with the
same ~2.5:1 shape the `app_landing` partial needs (`Image_Prompt_-_TEMPLATE.md`, PLACEMENT).

**Style 1 — Blueprint** (suits Version A)

> Create a precise, elegant line-art illustration in the style of an architect's blueprint, representing
> **Dossier, a personal professional portfolio and CV management application**.
>
> Background: a deep navy (#07182f) with a very faint technical grid. Draw everything in thin, even,
> pale blue-white lines (#dce6f2), as if drafted with a fine pen: an open document folder with résumé
> pages fanned out of it, a certificate with a small rosette seal, and a short stack of course or
> qualification cards. Running across the lower third, a single career path drawn as a stepped line
> that rises from left to right, with a few small circular milestones; draw this path and the
> milestones in warm gold (#fecc02), the only accent colour.
>
> The composition should suggest that a long professional history can be organised and a selection of
> it assembled into a tailored CV. Calm, engineered and exact rather than decorative.
>
> **Wide panoramic composition, approximately 2.5:1 aspect ratio** (e.g. 1983×793), main elements spread
> horizontally with generous dark negative space, most detail in the centre third so the edges can be
> cropped.
>
> No text, letters, numbers, readable labels, logos, UI screenshots, charts, people, photorealism,
> 3D rendering, glow effects or gradients other than the flat navy background.

**Style 2 — Glass at night** (suits Version B)

> Create a modern, softly lit digital illustration representing **Dossier, a personal professional
> portfolio and CV management application**.
>
> Background: dark graphite (#111418) with a subtle, low radial glow of deep teal behind the centre.
> In the centre, three or four translucent frosted-glass cards float slightly overlapping at different
> depths, like pages of a CV pulled out of a larger record; on them, only abstract lines and blocks
> suggest text, a small certificate seal and a skills chart without numbers. Beneath them runs a thin
> glowing timeline in teal (#3fb8af) with five small milestone dots, three of which connect upwards to
> the cards with faint lines.
>
> Mood: quiet, focused and premium, like a product launch page at night. Soft edge lighting on the
> glass, gentle depth of field, restrained colour: graphite, teal and soft white only.
>
> **Wide panoramic composition, approximately 2.5:1 aspect ratio** (e.g. 1983×793), the cards in the
> centre third with plenty of dark space either side.
>
> No text, letters, numbers, readable labels, logos, real UI screenshots, people, office scenes,
> bright neon, or busy backgrounds.

The chosen prompt goes into `App_Landing_Page_Prompts.md` (replacing the Dossier section, the old one
kept below it as "previous"), the image to `docs/design/landing-pages/Dossier_Landingpage_Wide.png`
and `app/assets/images/dossier-hero.png`.

## Review finding (Source: Review only)
* N/A: Source is Nik.

## What it touches
* **Code:**
  - `app/views/layouts/_top_nav.html.erb:7-15`: one Apps dropdown → two app menus, from `AppCatalog`.
  - new `app/models/app_catalog.rb` (Q-D1); new `layouts/_app_menu.html.erb` partial.
  - `app/views/pages/{chronicle,cookbook,dossier,event_tracker}.html.erb:5-7`: the subtitle reads the
    tag line from `AppCatalog` (Q-B4), so the menu and the landing page always say the same thing.
  - `app/views/layouts/application.html.erb:15`: `<body data-theme="…">`; a helper for the theme
    (e.g. `app/helpers/theme_helper.rb`), reading `@left_nav_section` (`navigable.rb:18`).
  - `app/assets/stylesheets/application.css`: the ~20 hex colours outside `:root` become tokens;
    a `[data-theme="professional"]` block; new menu item styles next to `.dropdown__menu` (`:362`);
    Personal token values per Q-B1; `@media print`.
  - `app/assets/images/dossier-hero.png` replaced (Block 3).
* **Permissions:** no persona gains or loses an action. Both menus are shown to everyone, as the Apps
  menu is today (Gary Guest included). No controller action is added or changed, so the
  persona-permission-auditor was not run.
* **Specs whose expectations change on purpose:**
  - `spec/features/layouts/top_nav_spec.rb:15-66, 113-120, 171-178, 225-…`: "Apps" → "Personal Apps"
    / "Professional Apps"; the alphabetical-order example becomes one per menu; `top-nav-apps` testid
    → `top-nav-personal-apps` / `top-nav-professional-apps`; new examples for the tag line.
  - `spec/features/pages/cookbook_spec.rb:45-47`, `spec/features/pages/dossier_spec.rb:61-63`:
    "Is reachable from the 'Apps' menu" → the right new menu.
  - `spec/features/guide_pages/story_guide_images_spec.rb`: Gary's Apps-menu screenshot.
  - new: `spec/models/app_catalog_spec.rb` (four sections), a request spec that Dossier pages render
    `data-theme="professional"` and every other app (and the pages outside apps) `personal`.
* **User Guide:** `docs/user-guide/story/01_gary_looks_around.md:25-27` describes the Apps menu and
  shows `images/gary_apps_menu.png`: rewrite for the two menus and retake the screenshot. Any app
  page screenshots of Dossier change colour; retake them with `GUIDE_SCREENSHOTS=1` (list in Block 2).
* **Templates, skills and plans (Block 4):**
  - `docs/context-prompts/templates/App_-_TEMPLATE.md:3`: "added to 'TopNav >> Personal Apps' or
    'TopNav >> Professional Apps'", plus a `Category:` and `Tag line:` line near the top.
  - `docs/context-prompts/templates/Image_Prompt_-_TEMPLATE.md` (STYLE): light palette for Personal,
    dark palette for Professional.
  - `.claude/skills/new-app-scaffold/SKILL.md:3, 23, 117, 155`, `references/block0-checklist.md:36, 54, 56-57`,
    `scripts/check_scaffold.rb:112-129` and the `builds-block-0-docket` eval: add the app to
    `AppCatalog` with its category and tag line instead of the `label: "Apps"` list; the checker
    reads the catalogue.
  - `future/Docket_App.md`, `future/Gallery_App.md`, `future/Snag_App.md`: a `Category:` line
    (Proposal: Docket Personal, Gallery Personal; Snag Personal per Q-B13) and a draft tag line;
    `Snag_App.md:53` reworded for the two menus.
  - `CLAUDE.md` "What this is": each app's category.
* **Data:** none. No migration; the category lives in code (Q-D1).

## PERMISSIONS
No persona's access changes: both menus and both themes are shown to everyone who can see the page
today. N/A — no controller actions are added or changed.

## Development blocks
Each block starts spec-first. **Block 1 is the first usable version** (the new menus, in today's
colours).

1. **App catalogue and the two menus** (`Main: feat:`). **Done 2026-12-17 (PR #175).** Added during the build: top nav spacing doubled, app menus as wide as the longest tag line (up to 32rem), the new-app-scaffold checker moved onto `AppCatalog`. `AppCatalog` with category and tag line
   (the landing pages' subtitles move into it, and the landing pages read it back);
   two menus with two-line items; specs above changed; Gary's guide chapter and screenshot.
2. **Two themes** (`Main: feat:`). **Done 2026-12-18 (PR #176).** Changed during the build: see "Changed during the build" under Block 2's test design; also buttons coloured per role (Q-T1 B), a light left nav in Personal (Q-T2 A), monospaced dates deferred (Q-T3 A), and a guard spec `spec/assets/theme_tokens_spec.rb`. Hex colours outside `:root` → tokens (a pure refactor commit
   first, `Main: refactor:`, no visual change); `data-theme` on `<body>`; Personal tokens and the
   `[data-theme="professional"]` block per Q-B1; print styles; theme request spec; retake guide
   screenshots; manual check of every Dossier page in `bin/dev` (tables, Browse tree, Confirm Dialog,
   Toasts, Popup, markdown editor, Timeline) for anything still light.
3. **Dossier image** (`Dossier: feat:`). **Done 2026-12-18 (PR #177).** The old light image is kept as `Dossier_Landingpage_Wide_Light.png`; the 960×540 thumbnail waits for the home page redesign. Nik generates it from the chosen prompt; Claude saves it and
   the prompt, and crops the 960×540 thumbnail the home page feature needs.
4. **Templates, scaffold and plans** (**Done 2026-12-18 (PR #177).** Also: the App template's design guidelines rewritten for the two themes; new-app-scaffold evals 33/33; Docket and Gallery Personal as proposals) (`Claude: feat:` for the skill and its eval, `Main: docs:` for
   templates, plans and CLAUDE.md). Re-run the new-app-scaffold eval.

Blocks 1 and 4 can ship together if small; Block 3 can ship any time after Q-B8.

## Test cases
* **Happy Path**
  - Gary Guest opens Personal Apps: sees Chronicle, Cookbook, Occasions in that order, each with its
    tag line; opens Professional Apps: sees Dossier with its tag line; clicking a name opens the app.
  - Uno User on `/dossier` (and a `/dossier/...` page): `<body data-theme="professional">`.
  - Uno User on `/cookbook`, `/chronicle`, `/event_tracker`, a recipe: `data-theme="personal"`.
  - `AppCatalog.personal` / `.professional` return the right apps in brand order.
* **Negative Path**
  - Dossier is not in Personal Apps; Chronicle, Cookbook and Occasions are not in Professional Apps.
  - There is no "Apps" button any more.
  - `AppCatalog` refuses an entry with an unknown category or a blank tag line (raises when loaded).
* **Alternative Paths**
  - Pages outside any app (Home, About, User Guide, User Settings, System Admin, Sign In) are
    `personal` (or per Q-B3).
  - Signed in as Charlie, Adam and Sam: the same two menus (System Admin menu still only for Sam).
  - The menus open with the keyboard and each item is one link (name and tag line inside it), so a
    screen reader reads "Cookbook, Our recipes…".
* **Edge Cases**
  - A category with one app (Professional) still renders a menu, not a bare link (or per Q-B7).
  - A long tag line wraps inside the menu width instead of widening it.
  - `@left_nav_section` nil (a controller without Navigable) → `personal`, no error.
  - Narrow screen: the shortened labels (Q-B9).

## Open questions

> A blank `A:` means "take the default".

### ⭐ Q-B1. Which Personal look? (Professional is locked as Version B)
* **Option A:** Version C, Linen and sage: serif headings, muted green accent; the clearest
  contrast with Professional.
* **Option B:** Version D, Daylight and dusk blue: rounded headings, pill buttons, muted blue
  accent; airy, a bit closer to Professional in feel.
* **Option C:** Version B's Personal half with a different accent colour (name it).

Default: **Option A** (Version C): no terracotta, calm rather than colourful, and paper-and-serif
against graphite-and-sans makes the two modes the easiest to tell apart.

A: **Option B, Version D (Daylight and dusk blue)** (Nik, 2026-12-17). Professional = Version B,
locked. Version A was too colourful; Version B's terracotta is replaced.

### ⭐ Q-B2. Does the top bar and footer change with the theme?
* **Option A:** they follow the theme (a shade darker for Professional, as in the mockups): the whole
  page feels like one mode.
* **Option B:** they stay exactly the same on every page: only the left nav and the content change;
  simpler, and the "site frame" never moves.

Default: **Option A**, as drawn; the difference between the two is small either way.

A: Option A (Nik, 2026-12-17).

### ⭐ Q-B3. Pages that aren't in an app (Home, About, Contact, User Guide, User Settings, System Admin, Sign In/Up)
* **Option A:** always Personal (light).
* **Option B:** Personal, except Dossier's User Guide pages, which are Professional.
* **Option C:** they keep the theme of the last app the user was in (stored on the Session, like the
  left nav section).

Default: **Option A**: simplest, and the home page feature will style the home page on its own.

A: Option A (Nik, 2026-12-17).

### ⭐ Q-B4. The tag lines
The four proposals are in the table under "Wanted" (shortened from the home page draft's summaries).
* **Option A:** use them as they are.
* **Option B:** use them with your edits (write them here or in the table).

Default: **Option A**.

A: Neither: each app's tag line is the subtitle already on its landing page (Nik, 2026-12-17). Proposal: the landing pages read it from `AppCatalog`, so the menu and the page can't drift apart.

### ⭐ Q-D1. Where does an app's category and tag line live?
* **Option A:** a Ruby constant (`AppCatalog`), changed by a commit. Same as every other app setting
  today.
* **Option B:** a database table edited by Sam on the "App Management" page (today a stub in the
  System Admin menu, `_top_nav.html.erb:32`). More work: a model, migration, admin pages, permissions.

Default: **Option A**; App Management can read from it later.

A: Option A (Nik, 2026-12-17).

### Q-B7. A menu with only one app (Professional Apps has only Dossier for now)
* **Option A:** a dropdown with one item, like the other menu (consistent; room to grow).
* **Option B:** a plain "Professional" link straight to Dossier until there's a second app.

Default: **Option A**.

A: Option A (Nik, 2026-12-17).

### Q-B8. Dossier landing image style (blocks Block 3 only)
* **Option A:** Style 1, Blueprint.
* **Option B:** Style 2, Glass at night.

Default: the style that goes with the version picked in Q-B1 (Blueprint for A, Glass for B).

A: Option B, Style 2 Glass at night (Nik, 2026-12-17). Locked.

### Q-B9. Narrow screens
* **Option A:** below 48rem the labels shorten to "Personal" and "Professional".
* **Option B:** keep the full labels and let the top bar wrap.

Default: **Option A**; the home page draft already hides the wordmark at the same width.

A: Option A (Nik, 2026-12-17).

### Q-B13. Snag's category (for Block 4)
Snag is about reporting problems with the site itself. Docket and Gallery are proposed as Personal.
* **Option A:** Personal.
* **Option B:** Professional (it shows how the site is tested and run).
* **Option C:** neither: leave it undecided in its plan until Snag is planned.

Default: **Option C**; `Snag_App.md:53` already asks whether it is an app at all.

A: Option A, Personal (Nik, 2026-12-17).

## Can wait

### Q-B5. Let users choose light or dark themselves?
* **Option A:** no, the app decides (this Change).
* **Option B:** add a "Light / Dark / Follow the app" preference to User Settings later.

Default: **Option A** now; Option B goes to DEFERRED if you want it.

A: Option A (Nik, 2026-12-17).

### Q-B6. Planned apps in the menus?
* **Option A:** only built apps in the menus; planned ones appear only on the home page ("Coming Soon").
* **Option B:** planned apps in the menus too, greyed out with "Coming soon".

Default: **Option A**: a menu is for going somewhere.

A: Option A (Nik, 2026-12-17). Added: a planned app is shown ("Coming soon", home page only) only
when it has all three of 1) a name, 2) a landing page image and 3) a tag line. Suggested approach:
include a `docs/context-prompts/future/<Name>_App.md` only when its plan has a tag line (a new line
in `App_-_TEMPLATE.md`, Block 4) and `docs/design/landing-pages/<Name>_Landingpage_Wide.png` exists.
Saved for the home page redesign; see DEFERRED.

### Q-B12. Web fonts
* **Option A:** system fonts only, as in the mockups (no files to load, nothing to license).
* **Option B:** self-host one font per mode (for example IBM Plex Sans, Source Serif) under
  `app/assets/fonts/`, so every visitor sees the same thing. About 100–200 KB per mode.

Default: **Option A**.

A: Option A (Nik, 2026-12-17).

## Deferred / Phase 2
* A user-chosen light/dark preference (Q-B5).
* The home page redesign (`tmp/bergstrom_home_page.zip`), a separate feature that should read
  `AppCatalog` instead of its own `HomeHelper` lists.
  - Its "Coming soon" apps (Q-B6): only planned apps with a name, a landing page image and a tag
    line, i.e. a `future/<Name>_App.md` with a `Tag line:` and a
    `docs/design/landing-pages/<Name>_Landingpage_Wide.png`. The draft's `HomeHelper` today lists
    Gallery, Logbook, Meeple and Voyage with a Lucide icon instead, and only Gallery has a plan.
* Moving `Navigable`, the landing pages and the `AppPermission` enum's display names onto
  `AppCatalog`.
* App Management in System Admin (Q-D1, Option B).
* Monospaced dates on Dossier pages (Professional B detail, Q-T3): needs a shared date class first.

---

# TEST DESIGN

## Block 1: App catalogue and the two menus

### Scope
Resources: `AppCatalog` (a fixed list in code, Q-D1) and the two top-bar menus built from it; the
four landing pages' subtitles, which now read the tag line from it.
Actions: List (each menu), Show (an app's landing page subtitle). **Create, Edit, Delete: not
applicable**: the catalogue is changed by a commit, not in the app. No states (no soft delete,
classification or drafts), no database, so no N+1 case.

Design the specs assume (Proposal):
* `AppCatalog::App = Data.define(:key, :brand, :path_helper, :category, :tagline)`; `key` is the
  `AppPermission` `app_name` (`event_tracker`, `blog_posts`, `recipes`, `dossier`).
* `AppCatalog.all`, `.personal`, `.professional` (each in brand order, ignoring case) and
  `.fetch(key)` (raises `KeyError` for an unknown key, so a typo in a landing page fails loudly).
* `App.new` raises `ArgumentError` for an unknown category, a blank tag line or a key that isn't an
  `AppPermission` app name.
* Menu testids `top-nav-personal-apps` / `top-nav-professional-apps` (each with `-menu`), item
  markup `<a class="dropdown__item app-menu__item"><strong class="app-menu__name">…</strong>
  <em class="app-menu__tagline">…</em></a>`: one link per app, name and tag line inside it.

### Persona × action matrix
Everyone sees the same menus, as with the Apps menu today. Pat Pending and Sue Suspended aren't
in the matrix: the feature doesn't touch sign-in or account status.

| Action | Gary | Uno/Ulrika | Charlie | Chris | Curtis | Adam | Sam |
|---|---|---|---|---|---|---|---|
| Personal Apps menu (Chronicle, Cookbook, Occasions) | ✔ | ✔ | ✔ | ✔ (same as Charlie, not specced) | ✔ (same, not specced) | ✔ | ✔ |
| Professional Apps menu (Dossier) | ✔ | ✔ | ✔ | ✔ (not specced) | ✔ (not specced) | ✔ | ✔ |
| Landing page subtitle = tag line | ✔ | ✔ (not specced) | ✔ (not specced) | — | — | ✔ (not specced) | ✔ (not specced) |
| "Apps" menu | ✘ gone | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ |

The top nav spec already has contexts for Gary, Uno, Charlie, Adam and Sam; each gets the new
shared examples. Ulrika, Chris and Curtis have the same role as Uno or Charlie, so they add nothing.

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Lists the Personal apps in brand order | — | — | `AppCatalog.personal.map(&:brand)` | `["Chronicle", "Cookbook", "Occasions"]` | model · spec/models/app_catalog_spec.rb |
| H2 | Lists Dossier as the only Professional app | — | — | `AppCatalog.professional.map(&:brand)` | `["Dossier"]` | model · app_catalog_spec |
| H3 | Gives each app its landing page subtitle as its tag line | — | — | `AppCatalog.fetch(key).tagline` for all four | the four sentences in the "Wanted" table, word for word | model · app_catalog_spec |
| H4 | Shows Chronicle, Cookbook and Occasions in the 'Personal Apps' menu, each with its tag line | Gary, Uno, Charlie, Adam, Sam | — | visit `/`, `click_button "Personal Apps"` | three links to `chronicle_path`, `cookbook_path`, `event_tracker_path`; each link's text contains its tag line | feature · spec/features/layouts/top_nav_spec.rb (shared example) |
| H5 | Shows Dossier in the 'Professional Apps' menu with its tag line | Gary, Uno, Charlie, Adam, Sam | — | `click_button "Professional Apps"` | link to `dossier_path` containing "Your whole career in one place, ready for any CV." | feature · top_nav_spec (shared) |
| H6 | Shows each app's name in bold and its tag line in italics | Gary | — | open both menus | each item has `strong.app-menu__name` with the brand and `em.app-menu__tagline` with the tag line | feature · top_nav_spec |
| H7 | Shows the tag line as each landing page's subtitle | Gary | — | visit each landing page | `.page-header__subtitle` has the tag line (literal text) | feature · spec/features/pages/cookbook_spec.rb, dossier_spec.rb (kept as they are), event_tracker_spec.rb (new example), spec/features/pages/chronicle_spec.rb (new file) |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | No longer shows an 'Apps' menu | Gary, Uno, Charlie, Adam, Sam | — | visit `/` | no button named exactly "Apps"; no `[data-testid='top-nav-apps']` | feature · top_nav_spec (shared; replaces "Shows the 'Apps' dropdown menu") |
| N2 | Doesn't list Dossier under 'Personal Apps' | Gary | — | within the Personal Apps menu | no link to `dossier_path` | feature · top_nav_spec |
| N3 | Doesn't list Chronicle, Cookbook or Occasions under 'Professional Apps' | Gary | — | within the Professional Apps menu | no link to the three paths | feature · top_nav_spec |
| N4 | Refuses an app with an unknown category | — | — | `App.new(…, category: :hobby)` | `ArgumentError` naming the category | model · app_catalog_spec |
| N5 | Refuses an app without a tag line | — | — | `tagline: ""` and `nil` | `ArgumentError` | model · app_catalog_spec |
| N6 | Refuses an app whose key isn't an AppPermission app name | — | — | `key: :photo_album` (singular) | `ArgumentError` | model · app_catalog_spec |
| N7 | Raises for an unknown key on fetch | — | — | `AppCatalog.fetch(:gallery)` | `KeyError` | model · app_catalog_spec |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Reaches Dossier from the 'Professional Apps' menu | Gary | — | `/` › Professional Apps › Dossier | on `dossier_path` | feature · dossier_spec.rb:61 (changed: was the 'Apps' menu) |
| A2 | Reaches Cookbook from the 'Personal Apps' menu | Gary | — | `/` › Personal Apps › Cookbook | on `cookbook_path` | feature · cookbook_spec.rb:45 (changed) |
| A3 | Shows the same two menus from inside an app | Charlie | — | visit `dossier_path`, then `cookbook_path`; open both menus | the same items as on `/` | feature · top_nav_spec |
| A4 | Still shows Sam the 'System Admin' menu next to the two app menus | Sam | — | visit `/` | buttons "Personal Apps", "Professional Apps", "Info", "System Admin" | feature · top_nav_spec (existing Sam context, extended) |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Every catalogued app's path helper is a real route | — | — | `url_helpers.public_send(app.path_helper)` for each | a path, no `NoMethodError` | model · app_catalog_spec |
| E2 | Keys and brands are unique | — | — | `all.map(&:key)`, `all.map(&:brand)` | no duplicates | model · app_catalog_spec |
| E3 | Lists every app exactly once across the two categories | — | — | `personal + professional` | same set as `all`, size 4 | model · app_catalog_spec |
| E4 | Shows 'Professional Apps' as a dropdown although it has one app | Gary | — | visit `/` | a button "Professional Apps" and a menu with one item, not a bare link (Q-B7) | feature · top_nav_spec |
| E5 | Marks both app menus for the User Guide's screenshots | Gary, Uno, Charlie, Adam, Sam | — | visit `/` | `[data-testid='top-nav-personal-apps'] [data-testid='top-nav-personal-apps-menu']`, same for professional (replaces the 'Apps' and 'Info' testid example; Info kept) | feature · top_nav_spec (shared) |
| E6 | Makes each menu item one link holding both name and tag line | Gary | — | `find_link(href: cookbook_path)` | its text is "Cookbook" followed by the tag line; there's no second link to the same path in the menu | feature · top_nav_spec |
| E7 | Captures Gary's guide screenshot of the Personal Apps menu | Gary | — | `open_dropdown("top-nav-personal-apps")` | `story/gary_apps_menu` image written | feature, js · spec/features/guide_pages/story_guide_images_spec.rb:32 (changed testid) |

### Checked by hand (not specced)
* Below 48rem the labels read "Personal" and "Professional" and the tag lines are hidden, so each
  item shows only the app's name (Q-B9, Nik 2026-12-17; CSS only).
* A long tag line wraps inside the menu instead of widening it.
* Gary's guide chapter `docs/user-guide/story/01_gary_looks_around.md:25-27` rewritten for the two
  menus; screenshot retaken with `GUIDE_SCREENSHOTS=1`.

### Assumptions and open questions
* Brand order ignores case; there's no Swedish letter in any brand yet, so no Swedish sorting case.
* The new-app-scaffold checker (`scripts/check_scaffold.rb:112-129`) parses `label: "Apps"`; it is
  updated in Block 1 to read `AppCatalog` instead (Nik, 2026-12-17), so it never fails between blocks.
  The rest of the skill's wording stays in Block 4.

## Block 2: Two themes

### Scope
No resources or actions: Block 2 changes how every page looks, not what anyone can do (Create,
List, Show, Edit, Delete: not applicable). What changes:
* `app/assets/stylesheets/application.css`: the colours still written as values outside `:root`
  become tokens (a refactor commit first, no visible change); `:root` gets Personal D's values;
  a `[data-theme="professional"]` block gets Professional B's; `@media print` uses the Personal
  values. New tokens: `--font-family-heading`, `--radius-button`, and left-nav tokens separate
  from the top bar's (`--color-leftnav-*`), because Personal D's left nav is light and the top bar
  stays dark.
* `app/views/layouts/application.html.erb:15`: `<body data-theme="<%= app_theme %>">`.
* New `app/helpers/theme_helper.rb`: `app_theme` returns `"professional"` when
  `@left_nav_section == :dossier`, otherwise `"personal"` (Q-B3: pages outside an app are Personal;
  the User Guide, including Dossier's guide pages, is `:guide_pages`, so Personal).

Found while gathering (`application.css`, line numbers as of 15c5a0e):
* **Every button is the same blue today on purpose** (`.btn-primary`, `-secondary`, `-danger`,
  `-primary-action` all use `--color-primary`, lines 891-945; rails-conventions views.md "Buttons":
  "there's no colour by intent"). The mockups show a different secondary and a red Delete. See Q-T1.
* **The left nav is dark on every page today** (`--color-nav-sidebar-bg #2d3a4a`, line 518), and
  shares `--color-nav-text` with the top bar. Version D's mockup has a light left nav. See Q-T2.
* Values left as they are, on purpose: `.organisation-logo` keeps its white background (line 3512)
  so logos stay readable on dark; the reaction face colours (lines 2806-2818) and the user status
  badges (2186-2191) aren't on Dossier pages; the two `var(--x, #fallback)` fallbacks (2092, 2151)
  become plain tokens.

### Questions for Block 2
> A blank `A:` takes the default.

#### ⭐ Q-T1. Button colours
* **Option A:** keep one colour for every button, as today's convention says, just in the new
  palette: dusk blue in Personal, teal in Professional.
* **Option B:** as in the mockups: primary in the accent colour, Back/Edit/Cancel in a pale
  secondary, Delete in red. Changes the rails-conventions button rule.

Default: **Option A**: it keeps a rule that was agreed in PR #72 and the block stays a pure recolour;
Option B can be its own Change.

A: Option B, follow the mockup (Nik, 2026-12-17). Personal: primary dusk blue `#3a5a8c`, secondary pale `#e8edf4`, Delete red; Professional: primary teal `#3fb8af`, secondary graphite `#232830` with a border, Delete red. The rails-conventions button rule changes in this block.

#### ⭐ Q-T2. The left nav in Personal apps
* **Option A:** light, as in the Version D mockup (pale blue `#eef2f7`, dark text, dusk blue for
  the current link); the top bar stays dark.
* **Option B:** stays dark as today (recoloured to D's deep blue-grey), so only the content area is
  light.

Default: **Option A**: it's what the locked mockup shows.

A: Option A, follow the mockup: light left nav in Personal (Nik, 2026-12-17).

#### Q-T3. Monospaced dates in Dossier (Professional B detail)
* **Option A:** not now; dates in Dossier are rendered in many partials without a shared class.
* **Option B:** add a `.date` class to Dossier's dates in this block.

Default: **Option A**, recorded under DEFERRED.

A: Option A, not now (Nik, 2026-12-17); see DEFERRED.

### Persona × action matrix
Not applicable: nobody gains or loses anything. The theme depends on the page, not the persona:
every persona, Gary Guest included, sees the same theme on the same page. The specs still visit
pages as the persona who can reach them (Gary for public pages, Uno for a signed-in page, Sam for
System Admin).

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Gives Dossier's landing page the Professional theme | Gary | — | GET `/dossier` | `<body data-theme="professional">` | request · spec/requests/theme_spec.rb |
| H2 | Gives a page inside Dossier the Professional theme | Charlie | an Engagement of Charlie's | GET a `/dossier/...` page | `data-theme="professional"` | request · theme_spec |
| H3 | Gives Chronicle, Cookbook and Occasions the Personal theme | Gary | — | GET `/chronicle`, `/cookbook`, `/event_tracker`, a recipe | `data-theme="personal"` | request · theme_spec |
| H4 | Maps each left nav section to its theme | — | — | `app_theme` with `@left_nav_section` = `:dossier` / `:recipes` / `:blog_posts` / `:event_tracker` | `"professional"` / `"personal"` ×3 | helper · spec/helpers/theme_helper_spec.rb |
| H5 | Gives both themes readable text and buttons | — | — | read each theme's tokens from `application.css`; compute WCAG contrast for text/background, secondary text/background, text/surface, button text/button, link/background, left-nav text/left-nav background | every pair ≥ 4.5:1 in both themes | spec/assets/theme_tokens_spec.rb (plain Ruby, no browser) |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Doesn't give Dossier's User Guide pages the Professional theme | Gary | a published Dossier guide page | GET it | `data-theme="personal"` (Q-B3) | request · theme_spec |
| N2 | Has no colour written as a value outside the token blocks | — | — | scan `application.css` outside `:root`, `[data-theme="professional"]` and `@media print` | no `#hex`, `rgb(`, `white`/`black` colour values, except an explained allowlist (organisation logo, reaction faces, status badges) | spec/assets/theme_tokens_spec.rb |
| N3 | Doesn't leave a Personal-only token undefined in Professional | — | — | every colour token set in `:root` is either set in `[data-theme="professional"]` or listed as shared (spacing, radii…) | no colour token missing | theme_tokens_spec |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Gives the same page the same theme whoever is signed in | Gary, Uno, Adam | — | GET `/dossier` as each | `professional` each time | request · theme_spec |
| A2 | Gives Dossier's reference-data pages the Professional theme | Adam | — | GET a `Dossier::ReferenceDataController` index (e.g. Industries) | `professional` | request · theme_spec |
| A3 | Prints in the light theme | — | — | `@media print` block | sets the Personal colour values for `[data-theme="professional"]` | theme_tokens_spec |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Gives pages outside any app the Personal theme | Gary, Uno, Sam | — | GET `/`, `/about`, `/session/new`, `/settings` (Uno), `/system_admin/users` (Sam), `/guide_pages` | `personal` each | request · theme_spec |
| E2 | Falls back to Personal when a page has no left nav section | — | — | `app_theme` with `@left_nav_section` nil, and with an unknown symbol | `"personal"`, no error | helper · theme_helper_spec |
| E3 | Keeps the Professional theme on Dossier's error-shaped pages | Charlie | — | GET a Dossier record that doesn't exist (redirect target) | the page it lands on has the right theme for its own section | request · theme_spec |
| E4 | Leaves the CV Word/PDF export unchanged | Charlie | — | export a CV Variant to PDF | existing export specs pass unchanged (the export doesn't use `application.css`) | existing specs, no new one |

### Changed during the build
* H3: `/recipes` has no index page; a public Cookbook page (Browse By Cuisine) is used instead.
* E3 dropped: a missing Dossier record redirects, and the page it lands on is already covered by
  H1-H3.
* H5 also checks Delete-coloured text (`--color-danger`) on cards, and the two button roles by their
  own tokens (`--color-btn-secondary-*`, `--color-btn-danger-*`).
* N3 caught a real bug before it shipped: `--color-info` is an alias of `--color-primary`, and CSS
  resolves an alias where it is declared, so it had to be repeated in the Professional block.
* Unused tokens removed (the old `--color-nav-link*`, `--color-nav-h1/h2`, three `--color-accent-*`
  aliases, `--color-nav-sidebar-bg`, `--color-nav-muted`, `--color-nav-text-active`,
  `--color-secondary-hover`): nothing referenced them.
* Professional also sets `color-scheme: dark`, so the browser's own controls (select arrows,
  scrollbars, date pickers) are dark too.

### Checked by hand
* Every Dossier page in `bin/dev` (Profile, Engagements, Assignments, Achievements, Skills,
  Credentials, Timeline, CV Variants, reference data, Browse, the Confirm Dialog, Toasts, Popup, the
  markdown editor, forms with errors): nothing left light-on-light or dark-on-dark.
* A Personal page of each app with the new look (rounded headings, pill buttons, light left nav).
* Print preview of a Dossier page: light.
* Guide screenshots retaken (`GUIDE_SCREENSHOTS=1`); every one changes colour, since Personal changes
  too.
