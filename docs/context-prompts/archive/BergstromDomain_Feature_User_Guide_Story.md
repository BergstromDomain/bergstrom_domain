# User Guide
* Update the userguide to become a continuous story told by the test users.
* Use the images found under @docs/test-data/images
* Each user tells the story from their point of view
* No need to describe every button nor every field but specific concepts such as the Data Classification, Contacts etc


## User Based
### Gary Guset
* [Introduction by Gary] I was introduced to this site by my friends Ulrika and Charlie and I decided to try it out
* Include screenshots of available apps and info pages on the top nav bar 
  * [Add a ToDo to do this action for each new app and/or info page]
* Describe basic navigations through each app with together with screenshots
  * No need to describe every button but describe concepts 
  * [Add a ToDo to update for each new app and/or new functionality within the app]
* Gary should notice a few limitations
  * Limited data - Gary thought Charlie had more blog posts and more events than what he could see
  * There are comments and reactions on blogposts but Gary can't see any "add" buttons available 
  * Gary can't see any CRUD actions on any app
* Detailed description on the signup process with screenshots
  * [Note] Only from Gary's point of view
  * [Note] Sam's view of how to approve the request should be under her story (not available in the normal user guide)

### Ulrika User
* Ulrika: As a user I can now add comments and reactions to blog posts and recipies
* Detailed description on how to add contacts
  * Connect to Charlie
* Describe how Ulrika can now select "Unrestricted or Contact Classifications" and will be able to see Charlies friends' events
* Still no create actions
  * [Future Enhancement - How should Users request to become Content Creators?]
* Settings page

### Charlie Content Creator
* Additional apps available
* Show basic CRUD functionality
* Detailed description of data classification
* Describe the 30 day retension when deleting data
* Show the Settings page per app
* Not able to create reference data
  * [Future Enhancement - How should Users request reference data?]


### Adam Admin
* CRUD reference data


### Sam System Admin
* Not visible in the "normal user guide"
* User management
* Restore data


## App Based
### Chronicle
* CRUD blog post
* CRUD reference data
* Markdown basics
* Filtering and Browsing
* Importing and Exporting

### Cookbook
* CRUD recipie
* CRUD reference data
* Filtering and Browsing
* Importing and Exporting

### Dossier
* CRUD jobb, i.e. Engagement and Assignment
* CRUD skills and achivements 
* CRUD reference data
* Filtering and Browsing
* Importing and Exporting

### Occasions
* CRUD people
* CRUD events
* CRUD reference data
* Filtering and Browsing
* Importing and Exporting







---

# PLAN (Claude, 2026-11-06)

## What exists today (checked in the code)
- Guide pages are Markdown files with front matter in `docs/user-guide/<app>/`, loaded by
  `bin/rails guide_pages:load[<app>]` (`GuidePageLoader`). Occasions has 8 pages, Chronicle 6
  and Cookbook 6. Dossier has **no pages**, and `GuidePage#app_section` has no `dossier` value.
- Screenshots come from `GUIDE_SCREENSHOTS=1` feature specs (`capture_guide_image`) and are
  saved to `docs/user-guide/<app>/images/`. Only Cookbook has any so far.
- **Every guide page is public.** `GuidePagesController#index/show` let anyone read every
  page, including the `admin` section. That means "Sam's story isn't in the normal user
  guide" can't be done with content alone; it needs a small code change (Block 1).
- **Restoring deleted items isn't only for system admins.** `can_administer?` is
  `admin? || system_admin?`, so Adam can also open Deleted Posts/Recipes and restore them.
- **The 30-day retention only covers Blog Posts, Recipes and Dossier
  Engagements/Achievements.** Deleting People and Events in Occasions is permanent, so
  Charlie's "30 days" section has to say which apps it applies to.
- The persona portraits in `docs/test-data/images/` are 1254px and about 1.6 MB each, and
  three file names are misspelt (`Contect`). The loader only accepts `images/<lowercase>.png`
  from the app's own folder.

## Proposed shape
- **The Story** (new section `story`, folder `docs/user-guide/story/`): one page per
  persona, read in order, each told in the first person with that persona's portrait at the
  top:
  1. Gary Guest: discovering the site
  2. Gary signs up
  3. Ulrika User: comments, reactions, contacts, settings
  4. Charlie Content Creator: creating content, classification, deleting, settings per app
  5. Adam Admin: reference data
  The story explains *concepts* and links to the app pages for step-by-step detail.
- **The App pages** (the "App Based" list): keep the existing Occasions, Chronicle and
  Cookbook pages as the reference manual, fill in what's missing from your list, and add
  Dossier.
- **Sam's story** (`admin` section, hidden from everyone except admins): User Management
  (approving Gary's request) and restoring data.
- A screenshot "story world" (`spec/support/guide_story_world.rb`): one fixed data set
  (Charlie's posts/events at all three classifications, Ulrika ↔ Charlie contact, Charlie's
  friends' events) shared by every guide-image spec. This way Gary *really* sees less than
  Ulrika, and the screenshots stay consistent between chapters.

## Blocks
- **Block 0: Groundwork.** Add `story` and `dossier` to `GuidePage#app_section`. Order the
  Story pages by file prefix rather than alphabetically. Copy the portraits into
  `docs/user-guide/story/images/` resized to about 300px with correct names (the originals
  stay where they are).
- **Block 1: Hide admin pages.** Admin-section guide pages are visible to admins and system
  admins only (index, show, search, left-nav TOC). Spec first.
- **Block 2: Story world + Gary.** Shared fixture, Gary's chapter, screenshots of the top nav
  (Apps/Info) and each app landing page, his three "limitations", and the full sign-up
  walkthrough including the pending state.
- **Block 3: Ulrika.** Comments and reactions (blog posts and recipes), contacts (requesting
  Charlie, Charlie confirming), what Contacts classification unlocks, the Settings page.
- **Block 4: Charlie.** CRUD across the apps, classification in depth, the 30-day retention
  (and where it doesn't apply), per-app Settings, no reference data.
- **Block 5: Adam + Sam.** Reference data CRUD; Sam's hidden chapter.
- **Block 6: App pages.** Fill the gaps in the app pages for Chronicle, Cookbook and Occasions
  (including screenshots for Chronicle and Occasions, which have none yet), and write new
  Dossier pages.
- **Block 7: ToDos.** Add the two ToDos you asked for to `BergstromDomain_ToDo.md`: update
  Gary's top-nav screenshots for each new app or info page, and update the story and app
  pages for each new app or feature. Also add your two Future Enhancements (requesting
  Content Creator, requesting reference data).

## Open questions
1. Should the Story replace the existing Overview pages, or sit beside them as its own
   section ("The Story") with the app pages kept as the reference manual? (Recommended:
   beside them.)
2. Should Sam's chapter be visible to admin + system_admin, or system_admin only?
3. Dossier is private CV data. Should Gary see Dossier at all in the story, or only from
   Charlie's chapter onwards?
4. Ulrika's request to Charlie: should Charlie's confirmation be shown in Ulrika's chapter
   (from her side only), or as a short aside in Charlie's?
5. Uno, Chris, Curtis, Pat and Sue aren't in the outline. Leave them out, or give
   Pat/Sue a one-paragraph cameo in Gary's sign-up chapter (what "pending"/"suspended" look
   like)?
6. Should portraits be one per chapter header only, or also used as small avatars next to
   each speaker's quotes?

## DECISIONS FROM PLAN GATE (2026-11-06)
1. **The Story replaces the Overview pages.** The three `01_*_overview.md` files go, and
   their concepts (classification, contacts, people/events, etc.) move into the persona
   chapters. The other app pages stay as the reference manual. `GuidePageLoader` never
   deletes rows, so the old Overview rows need a removal step (rake task or PROD-readiness note).
2. **Sam's chapter is for system admins only.** `admin`-section pages are visible to
   `system_admin` only. Adam (admin) doesn't see them either.
3. **Dossier first appears in Charlie's chapter.** Gary and Ulrika don't cover it.
4. **Contacts are covered in Ulrika's chapter,** with a short side note on Charlie confirming
   the request.
5. **Uno, Chris, Curtis, Pat and Sue are left out.**
6. **Portraits appear at the top of each chapter and as a small avatar beside the
   persona's quotes.** A quote is written as a blockquote that starts with the avatar image,
   and `application.css` sizes and rounds it.

## BLOCK PROGRESS
- **Blocks 0–1 done** (8605c64, fixed in dbf5567). Correction: the existing `admin` section already
  holds the "Managing … Reference Data" pages written for admins, so restricting it hid them from
  Adam. Sam's chapter now goes in a new `system_admin` section (`docs/user-guide/system_admin/`),
  which only system admins can see. `admin` is public again, as before.
- **Block 2 done** (fd4d065): `docs/user-guide/story/01_gary_looks_around.md` and
  `02_gary_signs_up.md`, with 18 screenshots. The shared world is
  `spec/support/guide_story_world.rb`; `spec/features/guide_pages/story_world_spec.rb` checks the
  chapters' claims on every CI run. Re-take the screenshots with
  `GUIDE_SCREENSHOTS=1 bundle exec rspec spec/features/guide_pages/story_guide_images_spec.rb`.
- **Block 3 done** (82507e3): `03_ulrika_joins_in.md`, with 13 screenshots. Charlie's side of the
  contact request is captured in a separate browser session (`using_session`). Signing out and back
  in within one js example raced the sign-out redirect.
- **Added on request (c3e56a6):** User Guide is in the top nav's Info menu (About, Contact, User
  Guide). Chapter 1 and its Info menu screenshot are updated to match.
- **Block 4 done** (f76d09b, 86b0a52): `04_charlie_creates.md`, with 12 screenshots. The three
  Overview pages are deleted. `GuidePageRetirer` and `bin/rails guide_pages:retire` remove their
  database rows (listed in `docs/user-guide/retired.yml`). Guide pages now get list bullets and
  spacing that the CSS reset had removed.
- **Block 5 done** (aa3ce5d): `05_adam_looks_after.md` (5 screenshots) and
  `docs/user-guide/system_admin/01_sam_manages_users.md` (5 screenshots, system admins only).
  The System Admin dropdown has the testid `top-nav-system-admin`. `story_world_spec.rb` now has
  37 checks, covering Adam's and Sam's claims too. Chapter 4's "she"/"he" for Ulrika and Adam are
  replaced with names, since their pronouns aren't stated.
- **Block 6 done** (a357189, 1914ae9, 1179047, 7f51f24):
  - Chronicle: 8 screenshots, a new *Writing In Markdown* page (pages renumbered 04→05 etc.).
    Guide pages now render Markdown tables (four existing pages used them and showed garbled
    text) and code blocks get a border.
  - Cookbook: Find By Ingredients and Download screenshots, link to the Markdown page. Its
    screenshot spec now travels in time before its `let!`s.
  - Occasions: 11 screenshots, taken in the story world. The event form has a testid.
  - Dossier: 7 new pages (6 in `dossier`, Reference Data in `admin`) with 15 screenshots of
    Charlie's career, and `spec/features/dossier/guide_claims_spec.rb` for the claims a reader
    could lose data over. Dossier's left nav now lists its guide pages like the other apps.
  - Screenshot specs: `spec/features/{blog_posts,recipes,events,dossier}/guide_images_spec.rb`.
- **Block 7 done** (docs only, no commit): `BergstromDomain_ToDo.md` has the two recurring
  ToDos (Gary's screenshots for each new app or Info page; the guide for each new app or
  feature) and the two Future Enhancements (requesting Content Creator; requesting reference
  data). The finished "User Guide content for Occasions, Chronicle and Core" item is removed,
  and the left-nav item points at the spec that now holds its workaround.
- Superseded by Block 4: The Overview pages hold the classification and contacts
  explanations that Ulrika's and Charlie's chapters replace. Delete them once those chapters
  exist, and add a step that removes their database rows (the loader never deletes).

## FINDINGS DURING BLOCK 2
**PENDING (2026-11-07):** the sign-up process isn't finished yet, and the owner will fix it before
the site is published. It's out of scope for this branch. When it lands, re-check Chapter 2
(`02_gary_signs_up.md`) and its screenshots against the final flow: the verification email, and
what a pending user sees when trying to sign in.
- **Pending and suspended users can sign in.** `SessionsController#create` and
  `start_new_session_for` never check `User#status`, so Gary can sign in right after submitting
  his request, with full app_user rights (comments, reactions, contacts). This contradicts the
  Sign Up page ("You can continue to use the website as a guest in the meantime"). Chapter 2
  only says that once approved, Gary signs in. The fix belongs in auth, not in this branch,
  unless asked.
- **No verification email is sent.** The Sign Up page says "You will be asked to verify your
  email address", but `RegistrationsController#create` has a TODO instead of a mailer, so the
  guide doesn't mention verification.

## FINDINGS DURING BLOCK 6
- **Crossed-out text is lost in posts and recipes.** Markdown `~~x~~` renders `<del>`, which the
  post/recipe sanitiser strips (it allows `s`), and the Formatted tab's strikethrough button saves
  no Markdown for it at all (ReverseMarkdown drops `<s>`). The Markdown page says so.
- **FIXED (b963ad1, branch feature/dossier-assignment-soft-delete): Deleting an Assignment permanently deleted its Achievements,** including ones in Deleted
  Achievements, and the confirm only says "This cannot be undone." Achievements are the data
  Dossier exists to protect. Possible fix: soft-delete Assignments, or name the Achievement count
  in the confirm.
- **An Achievement can't be moved to another Assignment** (`assignment_id` isn't permitted on
  update). The guide says so.
- **The Tech Stack is built for software testing** (System Under Test, Test Tools, Protocols), so
  other careers tick N/A a lot. The guide says to.
- **Edit Selection shows Achievement text in capitals,** styled as labels.
- **Chronicle naming:** Settings says "My Unpublished Posts", the menu says "My Draft Posts".
- **Occasions' Create Event form** uses the older `form-group` layout and labels the field
  "Classification", not "Visibility" as elsewhere.
- **No template for the Dossier import.** The format is the Bridge CV master list; the guide shows
  a short example taken from the spec fixture.

## FINDINGS DURING BLOCK 5
- **Suspending doesn't stop sign-in.** Same cause as the Block 2 finding: status is never checked
  at sign-in, and suspending doesn't end existing sessions either. Sam's page marks it as Pending.
- **A system admin can change their own role,** with no confirmation and no guard against
  removing the last system admin. Suspend is hidden on your own page, but Change Role isn't.
- **Approve and Reject stack unevenly** on a pending user's page (two `button_to` forms in
  `.action-group`), and the User Management status filter gives no sign which filter is active
  (every `.btn-*` is the same blue).
- **App Management** in the System Admin menu has no page (`path: nil`), so per-app permissions
  (`AppPermission`) can't be set from the site. Sam's page says it isn't built yet.
- **Naming isn't consistent across apps:** Chronicle has "Create A Blog Category" (and a "Create
  Blog Category" button), Cookbook and Dossier have "Add A …". CLAUDE.md says Add is for
  reference data.
- **The in-use delete message is technical:** "Cannot delete record because dependent blog posts
  exist" (Rails' default `restrict_with_error` text). Chapter 5 shows it as it is.

## FINDINGS DURING BLOCK 3
- **Users see settings for creating things.** Chronicle, Cookbook and Occasions Settings show
  every user a **Default Classification** (and Cookbook a **Default Language**) for creating
  content, but only Content Creators and above can create anything. Chapter 3 tells users to
  leave these alone. Possible fix: hide those fields below content_creator.
- **Users get "My Blog Posts" and "My Recipes" menus.** The Chronicle and Cookbook left menus
  show these groups (My Published / My Draft) to any signed-in user, including users who can't
  write. Chapter 3 doesn't mention them.
- **Guide pages can't show tables.** `GuidePage::RENDERED_BODY_ALLOWED_TAGS` has no
  `table`/`thead`/`tbody`/`tr`/`th`/`td`, so a Markdown table renders as nothing. Chapter 3 uses
  a list instead. Add the tags if a later chapter needs a real table.

## FINDINGS DURING BLOCK 4
- **Blog post and recipe bodies have no Markdown text styling either.** The CSS reset zeroes all
  margins and padding, so lists in rendered posts and recipes have no bullets or indent, and
  headings have no spacing. Block 4 fixed this for `.guide-page-body` only. The same rules, or a
  shared `.prose` class, would fix Chronicle and Cookbook.
- **Co-authors who are users can't edit.** A blog post's co-authors count as owners, but only
  Content Creators (and admins) get write access, so a co-author with the user role can see the
  draft but not edit it. Chapter 4 says so. Worth deciding whether that's intended.
- **Dossier is Restricted, not fully private.** Engagements default to `restricted` with no
  visibility field, so admins can open them by link, like any Restricted record. The Dossier
  landing page says "Everything you add is visible only to you." Chapter 4 mentions the admin
  exception.
- **Blog post Create returns to the Chronicle landing page** instead of the new post, so a writer
  has to find their draft under My Draft Posts.
