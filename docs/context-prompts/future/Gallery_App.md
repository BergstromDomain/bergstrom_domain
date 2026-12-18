# Gallery App

> **Draft, 2026-12-16.** A basic version written from the landing-page image
> (`docs/design/landing-pages/Gallery_Landingpage_Wide.png`) and its prompt. It replaces a copy of
> Docket's notes that was here by mistake. new-app-scaffold Phase 1 turns it into the full plan
> (`App_-_TEMPLATE.md`); the open questions at the end come first. Likely the largest personal app.

# TASK
* Plan the development of **Gallery**, a personal database for photos and videos, integrated into
  BergstromDomain. Technical name **`Photo_Album`** (already reserved: the `photo_albums` value in
  `AppPermission`/`UserAppSetting`, and the commit prefix).
* **Category:** Personal *(Proposal: Change_-_Personal_andProfessional_apps.md)*. In the Personal Apps menu, light theme.
* **Tag line:** Keep, sort, and share your photos and videos. *(Proposal: draft, change freely.)*
* Outline the development blocks. Before each block, summarise what's known and ask for confirmation
  and answers to design questions.
* TDD as usual, coverage above 95% per changed file.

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

# DESIGN GUIDELINES
* Same layout, left nav, buttons, toasts and confirm dialog as the other apps.
* Photo-first pages: grids of thumbnails, a full-width viewer with next/previous.
* Classification on every photo, video and album (restricted / contacts / unrestricted), defaulting to
  **restricted**: photos of people are the most sensitive content on the site.

# PERMISSIONS MATRIX (first sketch)

| Action | Gary | Uno/Ulrika | Charlie/Chris/Curtis | Adam | Sam |
|---|---|---|---|---|---|
| View unrestricted photos and albums | ✓ | ✓ | ✓ | ✓ | ✓ |
| View contacts-only photos | ✗ | contacts | contacts | ✓ | ✓ |
| Upload, edit, delete own | ✗ | ✗ | ✓ | ✓ | ✓ |
| Edit, delete anyone's | ✗ | ✗ | ✗ | ✓ | ✓ |
| Manage reference data (activities, …) | ✗ | ✗ | ✗ | ✓ | ✓ |

# DATA MODEL (first sketch)
* **MediaItem**: owner, kind (photo / video), the file (Active Storage), taken_at, latitude/longitude,
  camera/device, title, description, classification, soft delete.
* **Album**: owner, title, description, cover item, classification; **AlbumItem** (album, item, position).
* **Trip** or **Place**: name, dates, location (or reuse Dossier's Location?).
* **Activity** (reference data): Hiking, Climbing, Kayaking, Skiing, Camping, …
* **MediaItemPerson**: tags a Person (Occasions) in a photo.

# DEVELOPMENT BLOCKS (outline)
0. Scaffold (new-app-scaffold Block 0): landing page, nav, Policy, specs.
1. Upload and view one photo: a MediaItem with the file, thumbnail variants, show page, classification.
2. Bulk upload: many files at once, progress, read date and GPS from EXIF, duplicates detected.
3. Browse: a grid by date, filter by activity, trip and person; the shared Browse drill-down.
4. Albums: create, order, cover, share by classification.
5. Video: upload, a poster frame, play in the page, size limits.
6. Map: photos on a map by their location.
7. Links to other apps: People (Occasions), Activities (Logbook), Trips (Voyage), images in Chronicle posts.
8. Storage and performance: where the files live in PROD, cost, backups, N+1 checks on the grids.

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
