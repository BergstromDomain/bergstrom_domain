> **Draft, 2026-12-16; converted to the App template 2026-12-18.** A basic version written from the landing-page
> image (`docs/design/landing-pages/Gallery_Landingpage_Wide.png`) and its prompt. It replaces a copy of Docket's
> notes that was here by mistake. new-app-scaffold Phase 1 turns it into the full plan; the open questions at the
> end come first. Likely the largest personal app.

# TASK
* Plan the development of **Gallery**, a personal photo and video library app, to be integrated into BergstromDomain.
* The app should be named **Gallery** and added to 'TopNav >> Personal Apps', sorted alphabetically among existing apps.
* **Technical name:** **`Photo_Album`** (already reserved: the `photo_albums` value in `AppPermission`/`UserAppSetting`, and the commit prefix).
* **Category:** Personal (Nik, 2026-12-18). In the Personal Apps menu, light theme.
* **Tag line:** Keep, sort, and share your photos and videos. (Nik, 2026-12-18)
* **Landing page image:** `docs/design/landing-pages/Gallery_Landingpage_Wide.png` (exists; its prompt is in `App_Landing_Page_Prompts.md`).
* Outline the main development blocks for the app before writing any code.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this app needs an exception to any of these.

---

# APP DESCRIPTION
Gallery keeps the photos and videos of an active life (mountains, hiking, climbing, kayaking, skiing,
camping, travel, the people you were with) and lets you find them again: by trip, place, date, person
or activity, and as albums you put together.

What the landing image shows, and what each suggests the app does:

| In the image | Suggests |
|---|---|
| Photos and video frames with a play button | Photos **and** videos, played in the page |
| Camera, action camera, phone, SD cards | Uploading many files at once from different devices; keeping the original file |
| Map and compass | Where a photo was taken: location from the file's GPS data, a map view |
| Climbing, kayaking, skiing, camping, hiking | Activities as a way to browse (and a link to Logbook later) |
| Two people together, a group at sunset | People in photos (a link to Occasions' People), and who may see them |
| A photo book | Albums: a chosen, ordered set with a cover, possibly shared |
| A village by the sea, a lake view | Places and trips (a link to Voyage later) |

---

# DESIGN GUIDELINES
- Use the existing Authentication and Authorisation model (global roles: Visitor, App User, Content Creator, Admin, System Admin).
- Use the existing Data Classification model (Private / User's Circle / Public).
- The app should have its own landing page, consistent with other apps' landing pages.
- The app should have a left nav bar, consistent with other apps (see Left Navbar block).
- Follow the established design system: the app's Category theme (Personal: light, daylight and dusk blue, pill buttons, rounded headings; Professional: dark, graphite and teal, square buttons), all colours as tokens in `application.css`, Lucide icons, `.show-panel` / `.resource-form` conventions — flag if this app needs a deliberate departure.
- Buttons: use the existing `.btn`/`.btn-primary`/`.btn-secondary`/`.btn-danger`/`.btn-primary-action` classes — coloured per role (primary, secondary, Delete) and per theme, every colour a token; see rails-conventions `references/views.md`, Buttons. Button text is always title case (every word capitalised, no exceptions for minor words). A button that navigates back to an index/parent page is labelled plain `Back`, not `Back to X`. See rails-conventions' `references/views.md`, Buttons.
- All CSS lives in `app/assets/stylesheets/application.css` — it's the only stylesheet actually served (see rails-conventions' `references/views.md`, Stylesheets, before touching anything under `base/`/`layouts/`/`components/`).
- Page sizing: classify each of the app's resources as "normal" data (gets full-width New/Show/Edit pages) or "reference" data (gets narrow, centered New/Show/Edit pages, at the same width as its New/Edit form). New/Edit forms default narrow (`.resource-form` alone) — add `.resource-form--wide` for a normal-data resource. Show pages default full width (no wrapper) — wrap a reference-data resource's `.show-panel`s in `.page-content--half`. See rails-conventions' `references/views.md`, Page sizing.
- Use the existing global Toast component for Create/Update/Delete/Publish feedback (`Toastable` concern in `app/controllers/concerns/toastable.rb`, `shared/_toast` partial) — don't invent ad hoc flash messages. See the Toasts development block below.
- Pick one Lucide icon for the app itself (distinct from any per-item/taxonomy icons) — validate it exists in the installed `lucide-rails` set before committing to it. This app icon is what the Left Navbar's landing-page link and any future App Settings entry (see the User Settings feature) use; a mismatched or invalid icon name silently fails to render rather than raising. (Potential future improvement: derive this icon from the app's own landing-page image instead of picking one by hand.)
- Same layout, left nav, buttons, toasts and confirm dialog as the other apps.
- Photo-first pages: grids of thumbnails, a full-width viewer with next/previous.
- Classification on every photo, video and album (restricted / contacts / unrestricted), defaulting to **restricted**: photos of people are the most sensitive content on the site.

---

# PERMISSIONS MATRIX
*(First sketch.)*

| Action | Visitor | App User | Content Creator | Admin | Sys Admin |
|---|---|---|---|---|---|
| View unrestricted photos and albums | ✔ | ✔ | ✔ | ✔ | ✔ |
| View contacts-only photos | ✘ | contacts | contacts | ✔ | ✔ |
| Upload, edit, delete own | ✘ | ✘ | ✔ | ✔ | ✔ |
| Edit, delete anyone's | ✘ | ✘ | ✘ | ✔ | ✔ |
| Manage reference data (activities, …) | ✘ | ✘ | ✘ | ✔ | ✔ |

---

# DATA MODEL
*(Proposal: first sketch; settle it before the CRUD blocks.)*
* **MediaItem**: owner, kind (photo / video), the file (Active Storage), taken_at, latitude/longitude,
  camera/device, title, description, classification, soft delete.
* **Album**: owner, title, description, cover item, classification; **AlbumItem** (album, item, position).
* **Trip** or **Place**: name, dates, location (or reuse Dossier's Location?).
* **Activity** (reference data): Hiking, Climbing, Kayaking, Skiing, Camping, …
* **MediaItemPerson**: tags a Person (Occasions) in a photo.

---

# DEVELOPMENT BLOCKS
0. Scaffold (new-app-scaffold Block 0): landing page, nav, Policy, specs.
1. Upload and view one photo: a MediaItem with the file, thumbnail variants, show page, classification.
2. Bulk upload: many files at once, progress, read date and GPS from EXIF, duplicates detected.
3. Browse: a grid by date, filter by activity, trip and person; the shared Browse drill-down.
4. Albums: create, order, cover, share by classification.
5. Video: upload, a poster frame, play in the page, size limits.
6. Map: photos on a map by their location.
7. Links to other apps: People (Occasions), Activities (Logbook), Trips (Voyage), images in Chronicle posts.
8. Storage and performance: where the files live in PROD, cost, backups, N+1 checks on the grids.

---

# DEFINITION OF DONE (per block)
* For a brand-new app's first block: confirm the app's name exists in `AppPermission`'s
  `app_name` enum and in `.githooks/commit-msg`'s `APPS` list/`.gitmessage` (some, like
  Recipes/Photo_Album, are already reserved — others, like a new app not yet stubbed
  anywhere, are not). Add whichever is missing before the first commit needs it.
* Spec covers Happy / Negative / Alternative / Edge cases
* Red → Green → Refactor followed; full suite green, coverage not regressed
* RuboCop and Brakeman clean; bundler-audit clean
* Commit(s) follow `<App>: <type>: <description>` format
* Permissions Matrix respected and covered by tests for each role
* Toasts fire via `Toastable`/`to_toast_label` for Create/Update/Delete/Publish, per the Toasts block — no ad hoc `notice:`/`alert:` left behind
* Confirmed with me before moving to the next block

---

# DEFERRED / PHASE 2
* Face recognition, automatic tagging, editing images in the app, public share links, slideshow.

# OPEN QUESTIONS
1. Where do the files live in PROD (local disk, S3-compatible storage), and how big may a library get?
   This decides the cost and the backup method more than anything else in the app.
2. Videos: store the original, or transcode to one web format? Largest file allowed?
3. Keep the original file and its EXIF, or strip location data from what other people can download?
4. Is a Trip its own model here, or does it wait for Voyage?
5. Tag People from Occasions, or keep Gallery's own list of names?
6. Can contacts add photos to someone else's album (a shared trip album)?
7. Import from a folder or a phone export in bulk, through the data-import skill, for the existing library?
