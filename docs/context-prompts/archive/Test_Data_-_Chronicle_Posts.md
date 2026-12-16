# TASK
* Generate test data for Chronicle to support manual testing. 
* This is for manual/exploratory testing in a local dev database — not FactoryBot factories for
  the automated suite (those live under `spec/factories/` and should already exist or be added
  there separately if the feature needs new ones).

---

# SCOPE
* Create the following posts to test the applciation
* Isaac Newton
  * Approximately 500 words post
  * Category: History
  * Author(s): Any Content Creator + a co-author
  * Data: 
    * Text 
    * Image(s)
    * Table - Listing his top 3 discoveries (Laws of Motion, Universal Gravitation, Calculus)
* Laws of Motion
  * Approximately 500 words post
  * Category: Science
  * Author(s): Content Creator (same as for Isaac Newton)
  * Data: 
    * Text 
    * Image(s)
    * Formula(s)
    * Link back to Isaac Newton (also update Isaac Newton to have a link to this post)
* Universal Gravitation
  * Approximately 500 words per post
  * Category: Science
  * Author(s): Content Creator (different than for Isaac Newton)
  * Data: 
    * Text 
    * Image(s)
    * Formula(s)
    * Link back to Isaac Newton (also update Isaac Newton to have a link to this post)
* Ruby on Rails
  * Approximately 500 words post
  * Category: Technology
  * Author(s): Any Content Creator 
  * Data: 
    * Text 
    * Code snippets
    * Links to Github repos
* Getting better with Microsoft Office
  * Approximately 500 words post
  * Category: Education & Learning
  * Author(s): Any Content Creator 
  * Data: 
    * Text 
    * Embedded Word/Excel/PowerPoint files, i.e. display the app icon and have the file as a downloadable attachment
* Learn to edit Insta360 videos
  * Approximately 500 words post
  * Category: Photography & Video
  * Author(s): Any Content Creator 
  * Data: 
    * Text 
    * YouTube videos
* Getting Started With Markdown
  * Highlight the syntax for the end-user on how to:
    * Bold/Italic/Underline
    * Add bullet points and numbers
    * Add links to other blog posts as well as external links
    * Add images
    * Create tables
  * Category: Education & Learning
  * Author(s): Any Content Creator



---

# REALISM CONSTRAINTS
N/A
---

# GENERATION METHOD
* [x] `bin/rails console` script (one-off, not committed)
* [ ] `db/seeds.rb` addition (if this should be repeatable/shared)
* [ ] Import via existing `ImportService`/CSV, if the app supports it

---

# CLEANUP
* Ran as a one-off `bin/rails runner` script (not committed) against the dev DB — created
  BlogPost ids 13–18: Isaac Newton, Laws of Motion, Universal Gravitation, Ruby on Rails,
  Getting Better With Microsoft Office, Learn to Edit Insta360 Videos.
* Authors: Isaac Newton = Charlie Creator + Chris Creator (co-author); Laws of Motion = Charlie
  Creator (same as Newton); Universal Gravitation = Curtis Creator (different from Newton);
  Ruby on Rails = Chris Creator; Microsoft Office = Curtis Creator; Insta360 = Charlie Creator.
* All 6 posts published (`published_at` set) and `classification: unrestricted`, per follow-up
  request to make them all visible.
* Hero/inline placeholder images generated with ImageMagick and committed to
  `docs/test-data/images/chronicle/blog-posts/` (Newton, Laws of Motion, Universal Gravitation
  only — the other 3 posts have no image requirement in scope).
* No records need deleting if this data is discarded later — just destroy BlogPost ids 13–18
  (their BlogPostAuthor/attachment rows cascade via `dependent: :destroy`).
* Added a 7th post, "Getting Started With Markdown" (BlogPost id 19), via a second one-off
  `bin/rails runner` script (also not committed) — author Chris Creator, category Education &
  Learning, published/unrestricted like the rest. Body demonstrates each requested syntax as a
  markdown-language fenced code sample immediately followed by the live rendered result:
  bold/italic (native CommonMark), underline/strikethrough (raw `<u>`/`<s>` HTML passthrough,
  verified empirically — Markdown has no native underline syntax and GFM's `~~strike~~` gets
  stripped by the sanitizer since `<del>` isn't allowlisted), bullet and numbered lists, an
  internal link to the Isaac Newton post plus an external link to the canonical Markdown syntax
  reference (daringfireball.net), and an embedded image
  (`getting_started_markdown_hero.png`, added to the same fixtures directory). The tables
  section shows the standard pipe-table syntax only as a non-rendered code sample, with prose
  explicitly telling the reader it won't render as a real table in Chronicle today — verified
  empirically that a live pipe table sanitizes down to unstructured run-together text (worse
  than a plain list), consistent with the table gap already logged below.

---

# OPEN QUESTIONS
*(Running log of unresolved questions raised while generating data.)*
* `BlogPost#body` is plain Markdown sanitized to a fixed HTML tag allowlist on render
  (`table`/math markup/`iframe`/file-attachments are **not** in the allowlist and there's no
  attachment feature beyond a single `blog_image`). Four of this doc's data requirements
  can't be represented as designed, so they were approximated instead of faked:
  - Isaac Newton's "table" of top 3 discoveries → rendered as a bold-label bullet list.
  - "Formula(s)" (Laws of Motion / Universal Gravitation) → inline `` `code` ``
    (e.g. `F = ma`, `F = G(m1*m2)/r^2`), not real math typesetting.
  - Insta360's "YouTube videos" → plain Markdown links to placeholder URLs (`?v=PLACEHOLDER_*`,
    intentionally not real video IDs), not embedded players.
  - Microsoft Office's "embedded downloadable Word/Excel/PowerPoint files with app icon" →
    **not implemented at all**, described only in prose. `BlogPost` has no generic
    file-attachment mechanism today, and faking one via a raw `ActiveStorage::Attachment`
    outside the normal `blog_image` field would exercise a UI/feature that doesn't exist.
  - These four gaps are genuine product gaps worth turning into real feature backlog items
    (rich body content: tables, math, video embeds, file attachments) rather than something to
    special-case in a seed script.
