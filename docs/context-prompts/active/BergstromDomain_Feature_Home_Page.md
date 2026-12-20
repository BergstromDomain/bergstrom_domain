# Home page redesign

> **How to use this doc:** answer under OPEN QUESTIONS. ⭐ = needed before Block 1. A blank `A:` means
> "take the Default". Lines marked "Proposal:" are Claude's suggestions, not decisions.
> Mockup: `docs/design/home-page/Home_Page_Mockup.html` (open it in a browser).

* Status: Agreed (2026-12-18)
* Source: Nik's suggestion in `tmp/bergstrom_home_page.zip` (built against `a03dd24`, 2026-12-17,
  before the Personal and Professional split), plus four asks: 1) use the zip, 2) use the new fonts and
  styles, 3) add the apps that meet the "upcoming" rule, 4) add a home icon and a tab icon.
* Builds on: `archive/Change_-_Personal_andProfessional_apps.md` (PRs #175–#177): `AppCatalog`, the
  Personal D and Professional B themes, the "Coming soon" rule (Q-B6 there).

# TASK
* Plan the redesign of the home page (`pages#home`, `/`) for **Global — shared across BergstromDomain**,
  plus a logo for the top bar's Home link and an icon for the browser tab.
* **Confirmation gate:** before starting a new development block, summarise what you know so far
  (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design
  questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the
  four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>`
  commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly
  if this feature needs an exception to any of these.

---

# FEATURE DESCRIPTION
What a visitor sees on `/`, top to bottom (mockup section 2):

1. **Top bar:** the Mountain Stream logo (Q-B1, logo only per Q-B7) in place of today's plain "Home" text
   (`app/views/layouts/_top_nav.html.erb:5`); the rest of the bar as today.
2. **Hero (Personal, light):** "Hi, I'm Nik Bergström", the short intro, two buttons ("See My
   Professional Work" jumps to the Professional band, "Friends And Family" to the Personal one) and the
   climbing photo.
3. **Professional band (dark, Professional theme):** portrait, "More than 25 years in testing, now
   building with AI", Contact Me and LinkedIn; "How I build with AI" in four steps with a link to the
   blog; then the **Professional Apps** row: Dossier, its new dark image and its tag line.
4. **Personal band (light):** the **Personal Apps** row: Chronicle, Cookbook, Occasions, each with its
   landing image and tag line, linking to the app. Below it, **Coming Soon**: the planned apps that meet
   the rule, with a greyed image and no link. Today that's **Docket** and **Gallery** (see Upcoming apps).
5. **Join band (signed-out visitors only):** "Do we know each other?" and Sign Up.
6. The browser tab shows the new tab icon instead of today's placeholder (`public/icon.svg` is a red
   circle, `public/icon.png` 512×512), on every page.

All text in the hero and the Professional band is Nik's own, copied from the zip; change it freely.

## Upcoming apps ("Coming Soon")
The rule agreed in the Personal and Professional Change (Q-B6): a planned app is shown only when it has
**1) a name, 2) a landing page image and 3) a tag line**, i.e. `docs/context-prompts/future/<Name>_App.md`
has a `**Tag line:**` line **and** `docs/design/landing-pages/<Name>_Landingpage_Wide.png` exists.

*(Table as of 2026-12-18; the current list is `AppCatalog::UPCOMING`, kept honest by its rule spec.)*

| Plan in `future/` | Tag line | Landing image | Shown |
|---|---|---|---|
| Docket | "Make to-do lists, share them, and see what's due." | yes | **yes** |
| Gallery | "Keep, sort, and share your photos and videos." | yes | **yes** |
| Snag | "Report what's wrong with the site and follow it to a fix." | no | no (needs an image) |
| Logbook, Meeple, Relay, Songbook, Tasting, Verse, Voyage | no plan doc | yes | no (needs a plan with a tag line) |

The zip listed Gallery, Logbook, Meeple and Voyage with Lucide icons; by the rule, only Gallery qualifies,
and Docket joins it. How the page knows the list: Q-D1.

---

# SCOPE
* **Global.** One page (`app/views/pages/home.html.erb`), the top bar's Home link, the layout's `<head>`.
* **Existing pattern audit:**
  - The app lists: `AppCatalog` (`app/models/app_catalog.rb`) already holds every built app's brand,
    path, category and tag line; the top-nav menus read it. The zip's `HomeHelper` repeats names, paths
    and its own summaries. Proposal: the home page reads `AppCatalog` too, so menu, landing page and home
    page always say the same thing; the zip's longer summaries are dropped (Q-B5).
  - Landing images: each app's hero is in `app/assets/images/<route>-hero.png` (1983×793). The cards need
    16:9 thumbnails (the zip's 960×540 crops, which predate the new dark Dossier image).
  - The themes: `ThemeHelper#app_theme` sets `<body data-theme>`; home is Personal. The Professional band
    needs the Professional tokens inside one section: Proposal: `data-theme="professional"` on the band
    (the CSS selector is `[data-theme="professional"]`, not `body[...]`, so it already works on any
    element, screen only).
  - Buttons: `.btn`, `.btn-primary`, `.btn-secondary`; the zip's `home__button--yellow` and `--outline`
    are dropped for the role buttons.
* **Touches:** `pages/home.html.erb`, a new `pages/_app_row.html.erb` (or the zip's `_app_carousel`,
  Q-B6), `layouts/_top_nav.html.erb`, `layouts/application.html.erb` (`<head>` icon links),
  `application.css` (home section replaced), `app/assets/images/` (photos, thumbnails, logo),
  `public/icon.svg`, `public/icon.png` (and `public/apple-touch-icon.png`, Q-B2), `AppCatalog`.
* **Not touched:** the app landing pages, About, Contact, the other apps.

---

# DESIGN GUIDELINES
- Personal tokens for the page; Professional tokens for the Professional band only. No new colours: the
  zip's marine and yellow (`--home-marine`, `--home-yellow`) are not used. Every colour stays a token
  (`spec/assets/theme_tokens_spec.rb` fails on literals; the logo's colours live in the SVG files, not in
  CSS).
- Headings use `--font-family-heading` (rounded on Personal, IBM Plex Sans if installed on the
  Professional band); buttons use `--radius-button` (pill, or nearly square in the band).
- Buttons per role (rails-conventions `references/views.md`, Buttons), title case: "See My Professional
  Work", "Friends And Family", "Contact Me", "Sign Up". Text links: "Find Me On LinkedIn", "Read The Blog".
- Cards: image, **bold name**, *italic tag line*, like the menus. A built app's whole image links to it;
  a Coming Soon card has no link, a "Coming Soon" badge and a greyed image (Q-B3).
- **Logo:** `mountain-stream.svg` in the Swedish colours (yellow mountain, blue stream), the same on
  Personal and Dossier pages; `aria-label="Home"`. The tab icon is the same file, transparent background
  (checked at 16 px on light and dark tabs).
- Accessibility: one `h1`; each band has an `h2`; the jump buttons are links to `#professional` and
  `#personal`; images have `alt` text; the greyed cards keep 4.5:1 text contrast.
- Mobile: hero and Professional band stack; cards two across, then one.
- Print: the page prints light (the Professional block is screen-only).

---

# BEHAVIOUR SPEC
* **Signed out (Gary):** everything, including the Join band.
* **Signed in (any persona):** the same page without the Join band. Proposal: nothing else changes by
  role; the home page shows no user data.
* **Apps:** the Personal row lists `AppCatalog.personal`, the Professional row `AppCatalog.professional`,
  in brand order. A new built app appears on the home page as soon as it is in `AppCatalog` (with a
  thumbnail; a spec checks every catalogued app has one).
* **Coming Soon:** the planned apps that meet the rule, in brand order, under their category's row. If
  none qualify, the heading is not shown. A Professional planned app would appear in the Professional band.
* **Edge cases:** an app moving from planned to built (Block 0 adds it to `AppCatalog`) must not appear
  twice: Proposal: a spec checks no brand is in both lists. A planned app with a tag line but no image
  (Snag) is left out silently, and the spec says why.

## Data model
N/A: no tables. Proposal (Q-D1 Option A): `AppCatalog::UPCOMING`, a short list in code
(`brand`, `category`, `tagline`, `thumbnail`), plus a spec that reads the tracked plan docs and landing
images and fails when the list and the rule disagree.

---

# PERMISSIONS
N/A — no controller actions are added or changed. `pages#home` stays public
(`allow_unauthenticated_access`, `app/controllers/pages_controller.rb`); every persona sees the same
page, and only the Join band depends on being signed in. The persona-permission-auditor was not run.

---

# INTEGRATION / MIGRATION
* Specs whose expectations change on purpose:
  - `spec/features/pages/home_spec.rb`: `home-grid`, `home-audience-guests` and the old copy go; new
    examples for the hero, both bands, the app rows, Coming Soon and the Join band.
  - `spec/features/layouts/top_nav_spec.rb`: the Home link becomes the logo plus wordmark.
  - `spec/features/guide_pages/story_guide_images_spec.rb:30` captures `home-grid` as
    `story/gary_home`: capture the new page; retake Gary's screenshots.
* User Guide: `docs/user-guide/story/01_gary_looks_around.md` describes the home page: rewrite for the
  new one (the zip has a draft).
* Remove `app/assets/images/home-hero.png` (the collage) and the old `.home-grid*` CSS once nothing uses them.
* Rollout: one PR per block; the old page stays until Block 3 replaces it.

---

# DEVELOPMENT BLOCKS
Blocks 1–3 make the finished page. Block 1 alone is already visible on every page.

## Block 1: Logo and tab icon (`Main: feat:`)
**Done 2026-12-18 (PR #178).** As planned; the four menu screenshots in the User Guide were retaken.

* The Mountain Stream logo in the Swedish colours (Q-B1), `app/assets/images/logo/mountain-stream.svg`
  from the zip, as the top bar's Home link, logo only with `aria-label="Home"` (Q-B7), replacing the
  "Home" text.
* Tab icon: `public/icon.svg` and `public/icon.png` (512×512) replaced with the same logo, and
  `<link rel="icon">` tags in `application.html.erb`. No phone home-screen icon (Q-B2).
* Specs: top nav (logo with `aria-label` "Home" links to `/`, on a Personal and a Dossier page), a request
  spec for the icon links in `<head>`, the token spec stays green.

## Block 2: App cards data (`Main: feat:`)
**Done 2026-12-20 (PR #184).** 8 Personal and 5 Professional Coming Soon apps, 19 thumbnails; CI also
needed `action_text-trix` 2.1.21 for two new advisories.
* `AppCatalog::UPCOMING` per Q-D1 and Q-B11: every planned app whose `future/<Name>_App.md` has a Tag line
  and whose landing image exists, minus the apps already in the catalogue. On 2026-12-18 that is Gallery,
  Logbook, Meeple, Relay, Songbook, Tasting, Verse and Voyage (Docket until its Block 0 merges), plus
  Nik's five Professional apps once their docs and images exist. The rule spec fails when the list and the
  docs disagree.
* Thumbnails: `app/assets/images/app-thumbnails/<key>.jpg`, 960×540 centre crops of each landing image,
  including the new dark Dossier image (the mockup's `docs/design/home-page/thumbnails/` are these).
  A spec: every catalogued and upcoming app has its thumbnail.
* Done 2026-12-18 on this branch, before the code: Docket, Gallery and Snag plans converted to the App
  template; starter plans for Logbook, Meeple, Relay, Songbook, Tasting, Verse and Voyage; tag lines
  approved; Snag's image prompt added.
* Done 2026-12-19 on `feature/main-professional-coming-soon`: `AppCatalog::UPCOMING` (`Upcoming`: plan,
  brand, category, tag line; `slug` for the thumbnail) with `upcoming_personal` / `upcoming_professional`,
  and `spec/models/app_catalog_upcoming_spec.rb`, whose rule example reads the plan docs in `future/` and
  `active/` and the landing images and names any app to add or remove. Today: 8 Personal (Gallery,
  Logbook, Meeple, Relay, Songbook, Tasting, Verse, Voyage) and 2 Professional (AI Evaluation, AI-Assisted
  Testing; Agentic Engineering, Continuous Quality and AI Governance join as their images arrive).
  Agentic Engineering, Continuous Quality and AI Governance joined 2026-12-19 (5 Professional).
* Done 2026-12-19: thumbnails in `app/assets/images/app-thumbnails/<slug>.jpg`, 960×540 centre crops
  (resize to fill, then crop) of all 19 landing images, including the dark Dossier one. Named by slug, not
  by key as first planned: a built app's `slug` is its brand in lower case (`chronicle`, not `blog_posts`),
  an upcoming app's its plan name, so both lists use one scheme and match the mockup's names; `App#thumbnail`
  and `Upcoming#thumbnail` give the asset path. `spec/models/app_catalog_thumbnails_spec.rb`: every app has
  its thumbnail, 960×540, none unused. The crop trims the ends of the widest compositions (AI Governance's
  padlock, Continuous Quality's final check badge).

## Block 2a: Docket Block 0 (`Docket: feat:`, new-app-scaffold Phase 2, own PR)
## Block 2b: Snag Block 0 (`Snag: feat:`, new-app-scaffold Phase 2, own PR; needs `Snag_Landingpage_Wide.png`)
* With Occasions, Chronicle and Cookbook these make the five Personal apps of the ring (Q-B11). All five
  must be ready before the first deploy.

## Block 3: The new home page (`Main: feat:`)
* `pages/home.html.erb` per the mockup; the 3D carousel (Q-B6, Q-B10: a Stimulus controller, drag,
  buttons and arrow keys, reduced-motion grid fallback, `js: true` specs); the Professional band with
  `data-theme="professional"`.
* Photos: `home-climbing.jpg` from the zip; the portrait per Q-B4.
* CSS: the home section rewritten with tokens; old `.home-grid*` and `home-hero.png` removed.
* Specs as in INTEGRATION; Gary's guide chapter and screenshots.
* **Portrait (Nik, 2026-12-20):** no larger photo yet, so Block 3 ships with a placeholder image
  (`app/assets/images/home/portrait-placeholder.svg`, a neutral silhouette in the band's colours) and
  **Snag #113** (development) tracks replacing it with the real photo. Q-B4 stays Option A.

**Built 2026-12-20 on `feature/main-home-page`** (Nik: "Let's build it"; LinkedIn per Q-B14 Option B):
* `pages/home.html.erb` with `pages/home/_ring` and `_card`; `carousel_controller.js` (3D only on a wide
  screen with motion allowed; the ring is tilted 6° as if seen from above); CSS section 15 rewritten;
  `home-hero.png` and `.home-grid*` removed; `app/assets/images/home/climbing.jpg` and
  `portrait-placeholder.svg`.
* Guide chapters 1 and 2 rewritten, Gary's screenshots retaken. The screenshot helper switches lazy
  images to load before a capture and refuses a broken image (review round 1).
* Found at phone width: the top bar is wider than a phone on every page (465 px on 390 px), not only home;
  **Snag #114**. The home page itself fits.

**Done 2026-12-20 (PR #189).** Beyond the plan: only the front card opens its app, a click on a side card
brings it to the front; a band leaves out its Coming Soon ring when nothing in it is planned. Open: Nik's
real portrait (Snag #113), the top bar on phones (Snag #114), the drag-guard spec gap in
`BergstromDomain_ToDo.md`.

---

# DEFINITION OF DONE (per block)
* Spec covers Happy / Negative / Alternative / Edge cases
* Red → Green → Refactor followed; full suite green, coverage not regressed
* RuboCop and Brakeman clean; bundler-audit clean
* Commit(s) follow `<App>: <type>: <description>` format
* `spec/assets/theme_tokens_spec.rb` green: no colour literals, contrast 4.5:1 in both themes
* Checked by Nik in `bin/dev` at desktop and phone width, signed out and signed in, and the tab icon in
  a light and a dark browser
* Confirmed with me before moving to the next block

---

# DEFERRED / PHASE 2
* Reading "Coming Soon" straight from the plan docs at runtime (Q-D1 Option B).
* Phone home-screen icon (`apple-touch-icon.png`, Q-B2): left for now.
* A web app manifest (`manifest.json`, installable site), if wanted.
* Dark-mode variant of the tab icon (`prefers-color-scheme` inside the SVG).

---

# OPEN QUESTIONS

## ⭐ Needed before Block 1

**⭐ Q-B1. Logo (Home link and tab icon).** Mockup section 1.
* **Option A:** Berg och ström: a mountain with a stream running down it (the zip's idea, redrawn).
* **Option B:** Mountain home: a house outline with a mountain inside. Reads as "Home" first.
* **Option C:** Line peaks: two peaks over a wave, drawn as lines like the site's Lucide icons.

Default: **Option A**: it says "Bergström" and is the boldest shape at 16 pixels.

A: Option A, in the Swedish colours: the zip's `mountain-stream.svg` as it is (yellow #fecc02 mountain, blue #1f7fc0 stream). "Simple with several hidden meanings including my passion for climbing" (Nik, 2026-12-18). The colours live in the SVG, not in CSS tokens, so the logo looks the same on Personal and Dossier pages.

**⭐ Q-B7. Top bar Home link: logo only, or logo and "Bergstrom Domain"?**
* **Option A:** logo and wordmark (as in the mockup and the zip); on narrow screens, logo only.
* **Option B:** logo only, everywhere.

Default: **Option A**: new visitors learn the site's name; the narrow-screen rule keeps the bar short.

A: Option B, logo only (Nik, 2026-12-18). The link keeps `aria-label="Home"` for screen readers.

**Q-B2. Phone home-screen icon too?**
* **Option A:** yes, `apple-touch-icon.png` (180×180) alongside the tab icon.
* **Option B:** tab icon only.

Default: **Option A**: one more file, and the site looks right when saved to a phone.

A: Leave for now (Nik, 2026-12-18); moved to DEFERRED. (It is only an image file a phone uses when someone saves the site to their home screen: no phone number or personal data goes in the repo.)

## Needed before Block 2

**Q-D1. Where does the home page get the Coming Soon list?**
* **Option A:** a short list in code (`AppCatalog::UPCOMING`), plus a spec that reads the plan docs and
  landing images and fails when the list breaks the rule. Adding a planned app is a one-line commit that
  the spec prompts.
* **Option B:** read `docs/context-prompts/future/*_App.md` and `docs/design/landing-pages/` when the page
  loads. Always current, but the running app then depends on planning docs and design files.

Default: **Option A**: the site doesn't read its own planning docs in production, and the spec keeps the
rule enforced.

A: Option A, in code (Nik, 2026-12-18).

**Q-B3. Coming Soon cards.**
* **Option A:** the app's landing image, greyed, with a "Coming Soon" badge (mockup). Uses the image the
  rule requires.
* **Option B:** a Lucide icon and "Coming Soon", as in the zip.

Default: **Option A**: the images are already made and look better than an icon.

A: Option A, greyed images (Nik, 2026-12-18).

## Needed before Block 3

**Q-B4. The portrait in the Professional band.** The zip's `home-portrait.jpg` is 77×100 pixels, too
small to look sharp.
* **Option A:** you supply a larger one (at least 400×400).
* **Option B:** use your Profile photo from Dossier.
* **Option C:** no portrait; the climbing photo in the hero is enough.

Default: **Option A**, falling back to C if no photo arrives before Block 3.

A: Option A: Nik will find or take a larger photo (2026-12-18). Block 3 waits for it, or ships without the portrait (Option C) if it isn't ready.

**Q-B5. Card text: the tag line, or the zip's longer summaries?**
* **Option A:** each app's tag line from `AppCatalog`, the same words as the menus and landing pages.
* **Option B:** the zip's longer summaries (e.g. Dossier: "One source of truth for a career: …").

Default: **Option A**: one wording in one place.

A: Option A, tag lines (Nik, 2026-12-18).

**Q-B6. App rows: grid or carousel?**
* **Option A:** a grid that wraps (three across on a wide screen). No JavaScript.
* **Option B:** the zip's carousel with Previous and Next arrows (Stimulus, js specs).

Default: **Option A**: with three built apps and two planned ones, nothing needs scrolling yet; the
carousel goes to DEFERRED.

A: Neither: a 3D carousel like `tmp/3d-carousel-mouse-touch.webp` (cards on a rotating ring, turned by dragging with the mouse or a finger) (Nik, 2026-12-18). Details in Q-B10.

**Q-B8. The Professional band: dark or light?**
* **Option A:** dark (Professional theme), so the page shows the split the menus make (mockup).
* **Option B:** light like the rest of the page, with teal accents only.

Default: **Option A**: it's the clearest signal of "this part is for work".

A: Option A, dark (Nik, 2026-12-18).

## Raised by the answers (needed before Block 3)

**Q-B10. The 3D carousel (Q-B6).** The reference image is a ring of cards seen from slightly above,
turned by dragging. Today there are 3 built Personal apps, 2 Coming Soon and 1 Professional app, and a
ring needs about 5 or more cards to read as a ring.
* **Option A:** one ring in the Personal band with the Personal apps and the Coming Soon cards (5 today);
  Dossier stays a single wide card in the Professional band until a second Professional app exists.
* **Option B:** one ring for every app (6 today) in its own band between the two, Professional and
  Personal mixed, each card marked with its category.
* **Option C:** a ring in each band; the Professional ring has a single card for now.

Default: **Option A**: five cards make a ring, and Dossier gets the attention a lone card deserves.
Proposal, whichever option: the front card is the one you can open; Previous and Next buttons and the
arrow keys turn the ring too (keyboard and screen-reader users can't drag); it turns only when dragged or
clicked, never by itself; with "reduce motion" switched on in the operating system it falls back to the
flat grid; on phones it is a swipeable row. A small prototype goes into the mockup before Block 3.

A: Option A (Nik, 2026-12-18): "Motivates me to have 5 apps ready when I deploy the first version." The Proposal bullets (front card opens, buttons and arrow keys, no auto-spin, reduced-motion grid, swipe row on phones) taken as written.

**Q-B11. Which apps are in the Personal ring?** (raised 2026-12-18, when the starter plans made nine
Personal apps qualify for Coming Soon.)

A: Nik, 2026-12-18: "Docket and Snag are the next two personal apps, which would make it 5; let's scaffold
the apps so that the first carousel can be built. This means that these 5 apps will have to be ready before
deploying the site. The others can stay in coming soon. For the professional apps I also have a good idea of
the first 5 for the coming soon, so I can create the image and taglines for those." So: the ring holds the
five built Personal apps (Occasions, Chronicle, Cookbook, Docket, Snag); the other Personal apps stay
Coming Soon; the Professional band gets Dossier plus Nik's five Professional Coming Soon apps.
Proposal (see Q-B12): Coming Soon cards are a row of small greyed cards under each band's main cards.

**Q-B12. Where do the Coming Soon cards go, now that they're not in the ring?**
* **Option A:** a row of small greyed cards under the ring (Personal) and under Dossier (Professional).
* **Option B:** a second, smaller ring of Coming Soon cards in each band.
* **Option C:** Professional gets its own ring (Dossier plus its five Coming Soon), Personal Coming Soon
  as a row under the Personal ring.

Default: **Option A**: one ring is the showpiece; a quiet row says "more to come" without competing.

A: Option B (Nik, 2026-12-18): a second, smaller ring with greyed Coming Soon cards.

**Q-B14. (Block 3) Where does "Find Me On LinkedIn" go?** The mockup has the link but no address.
* **Option A:** read it from your Dossier Profile's LinkedIn URL (it is set on development); the link is
  left out when the Profile has none. Nothing is typed into the repo, and it follows the Profile when you
  change it. Which Profile: the first System Admin's (the same rule as the Snag reporter).
* **Option B:** write the address into the page (a constant in code).
* **Option C:** leave the link out for now.

Default: **Option A**: one place to keep it, and production shows it as soon as your Profile is loaded.

A: Option B (Nik, 2026-12-20): https://www.linkedin.com/in/niklasbergstrom/ ("Let's build it").

## Can wait

**Q-B9. The hero and Professional band text** is copied from the zip as you wrote it, including
"Cookbook's first 13 blocks were finished in three days". Any changes? Edit the mockup's text in this
answer, or leave blank to keep it.

A:

---

# TEST DESIGN

## Block 1: Logo and tab icon
No resources or data: Block 1 changes the top bar's Home link on every page and the `<head>` icon links.
Create, Edit and Delete don't apply; "List/Show" is every page rendering the bar. No persona sees
anything different from another (the bar's Home link is the same signed in or out), so one signed-out
and one signed-in persona are enough.

| ID | Title | Persona | Steps | Expected | Level / file |
|---|---|---|---|---|---|
| H1 | Shows the Mountain Stream logo as the Home link | Gary Guest | visit `/` | a link to `/` with `aria-label="Home"` containing `img[src*='mountain-stream']` | feature `spec/features/layouts/top_nav_spec.rb` (replaces "Shows the 'Home' link") |
| H2 | Links the tab icon on every page | Gary Guest | GET `/`, `/dossier`, `/cookbook` | `<link rel="icon" type="image/svg+xml" href="/icon.svg">` and `<link rel="icon" type="image/png" href="/icon.png">` in `<head>` | request `spec/requests/tab_icon_spec.rb` |
| H3 | Takes a signed-in visitor home from inside an app | Charlie | visit `cookbook_path`, click the logo | lands on `/` | feature, top_nav_spec |
| N1 | Has no plain "Home" text link left | Gary Guest | visit `/` | no link whose visible text is "Home" | feature, top_nav_spec |
| A1 | Shows the same logo on a Dossier (Professional) page | Uno User | visit `dossier_path` | `body[data-theme='professional']` and the same `mountain-stream` logo link | feature, top_nav_spec |
| E1 | Serves an SVG tab icon that is the logo, not the placeholder | — | read `public/icon.svg` | is the same drawing as `app/assets/images/logo/mountain-stream.svg` (no red circle) | request, tab_icon_spec (Edge Cases) |
| E2 | Has a 512×512 PNG fallback | — | read `public/icon.png` header | PNG, 512×512 | request, tab_icon_spec (Edge Cases) |
| E3 | Keeps every colour a token | — | run `spec/assets/theme_tokens_spec.rb` | green: the logo's colours are in the SVG, the CSS adds sizes only | existing spec |

Manual (`bin/dev`): the tab icon in a light and a dark browser tab; the logo on a phone-width page; the
logo on Dossier pages.

## Block 3: The new home page

Resources: no data is created or changed. "List/Show" is `/` for every persona; Create, Edit and Delete
don't apply. The page is public; the only difference by persona is the Join band (signed out only), so
Gary and one signed-in persona (Uno) cover it, with Sam once to show a System Admin sees no extra.
The carousel is a Stimulus controller (`carousel_controller.js`) on a plain list of cards: without
JavaScript every card and link is still there (the non-JS feature specs prove it). Text is the mockup's
(Q-B9 blank: kept as written).

| Persona | `/`: hero, both bands, rings | Join band + Sign Up |
|---|---|---|
| Gary Guest | ✔ | ✔ |
| Uno User / Sam SysAdmin (any signed in) | ✔ (same page) | ✘ not shown |

### Happy Path
| ID | Title | Persona | Steps | Expected | Level / file |
|---|---|---|---|---|---|
| H1 | Shows Gary the hero with the climbing photo | Gary | visit `/` | one `h1` "Hi, I'm Nik Bergström", the intro, `img` `home/climbing` with its alt | feature `spec/features/pages/home_spec.rb` |
| H2 | Jumps from the hero to each band | Gary | visit `/` | "See My Professional Work" → `#professional`, "Friends And Family" → `#personal`; both ids exist | feature, home_spec |
| H3 | Shows the Professional band in the dark theme with the portrait placeholder | Gary | visit `/` | `section#professional[data-theme='professional']`, h2 "More than 25 years in testing, now building with AI", `home-portrait` img `portrait-placeholder` with alt, "Contact Me" → `contact_path` | feature, home_spec |
| H4 | Shows "How I build with AI" in four steps with a link to the blog | Gary | visit `/` | an `ol` of Plan, Test first, Build, Check; "Read The Blog" → `chronicle_path` | feature, home_spec |
| H5 | Shows Dossier as the Professional app card | Gary | visit `/` | card with `app-thumbnails/dossier`, **Dossier**, its AppCatalog tag line, the card links to `dossier_path` | feature, home_spec |
| H6 | Shows the five Personal apps in the ring, in brand order | Gary | visit `/` | `home-ring-personal` holds Chronicle, Cookbook, Docket, Occasions, Snag (from `AppCatalog.personal`), each with thumbnail, tag line and link to its path | feature, home_spec |
| H7 | Shows the Coming Soon rings, greyed, in each band | Gary | visit `/` | `home-ring-personal-soon` has the 8 `AppCatalog.upcoming_personal`, `home-ring-professional-soon` the 5 professional ones; each card has a "Coming Soon" badge | feature, home_spec |
| H8 | Shows Gary the Join band | Gary | visit `/` | h2 "Do we know each other?", "Sign Up" → `sign_up_path` | feature, home_spec |
| H9 | Turns the ring with Next | Gary | visit `/` (js), click Next on the Personal ring | the front card changes from Chronicle to Cookbook (`aria-current` / `data-front`), and the ring's rotation changes | feature js `spec/features/pages/home_carousel_spec.rb` |
| H10 | Opens the app on the front card | Gary | js: click the front card | lands on `chronicle_path` | feature js, home_carousel_spec |

### Negative Path
| ID | Title | Persona | Steps | Expected | Level / file |
|---|---|---|---|---|---|
| N1 | Hides the Join band from a signed-in visitor | Uno | sign in, visit `/` | no "Do we know each other?", no Sign Up link in the page body; the rest is there | feature, home_spec |
| N2 | Gives a Coming Soon card no link | Gary | visit `/` | no `a` inside any Coming Soon card | feature, home_spec |
| N3 | Has nothing left of the old grid page | Gary | visit `/` | no `home-grid`, no `home-hero.png`; "For Recruiters" gone | feature, home_spec |
| N4 | Keeps the cards behind the front one out of the Tab order | Gary | js: visit `/` | only the front card's link has no `tabindex="-1"`; after Next, the new front card's does | feature js, home_carousel_spec |

### Alternative Paths
| ID | Title | Persona | Steps | Expected | Level / file |
|---|---|---|---|---|---|
| A1 | Turns the ring with Previous and the arrow keys | Gary | js: Previous; focus the ring, ArrowRight, ArrowLeft | front card moves back to Snag (wraps), then forward and back | feature js, home_carousel_spec |
| A2 | Brings a side card to the front instead of opening it | Gary | js: click a card that isn't at the front | stays on `/`; that card is now the front card | feature js, home_carousel_spec |
| A3 | Turns the ring by dragging | Gary | js: drag the ring left by a card's width | the front card is the next one | feature js, home_carousel_spec |
| A4 | Shows a System Admin the same page | Sam | sign in, visit `/` | the same bands and rings as Uno; no Join band | feature, home_spec |
| A5 | Links to Nik's LinkedIn (Q-B14 Option B) | Gary | visit `/` | "Find Me On LinkedIn" → `https://www.linkedin.com/in/niklasbergstrom/`, opening in a new tab (`rel="noopener"`) | feature, home_spec |

### Edge Cases
| ID | Title | Persona | Steps | Expected | Level / file |
|---|---|---|---|---|---|
| E1 | Shows every catalogued app once, never as both built and Coming Soon | Gary | visit `/` | every `AppCatalog.all` brand has exactly one card; no `UPCOMING` brand is also built | feature, home_spec |
| E2 | Turns all the way round | Gary | js: Next five times | Chronicle is at the front again | feature js, home_carousel_spec |
| E3 | Lays the rings flat when the system asks for less motion | Gary | js with `prefers-reduced-motion: reduce` (Chrome DevTools emulation) | the ring has no 3D transform (`transform: none`), all cards side by side; Next/Previous hidden | feature js, home_carousel_spec |
| E4 | Keeps headings and images accessible | Gary | visit `/` | one `h1`; each band has an `h2`; every `img` has an `alt` (Coming Soon images `alt=""`, their names are text) | feature, home_spec |
| E5 | Keeps every colour a token | — | `spec/assets/theme_tokens_spec.rb` | green with the new home CSS | existing spec |
| E6 | Retakes Gary's home page screenshots | — | `story_guide_images_spec.rb` | captures the new hero (`gary_home`) and the Join band (`gary_sign_up_button`); guide chapters 1 and 2 describe the new page | feature (guide), docs |

Manual (`bin/dev`): desktop and phone width (the rings become a swipeable row), signed out and signed in;
drag with the mouse and a finger; the Professional band in the dark theme; reduced motion on in the OS.

