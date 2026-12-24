# Views, the left nav and CSS

## File headers

- A new `.html.erb` file does **not** start with a `<%# path/to/file.html.erb %>` comment (it
  breaks ERB highlighting in VS Code). Old files that have one stay as they are. A comment
  that explains the partial's locals is fine (`app/views/shared/_info_tip.html.erb`).
- Ruby files do start with `# path/to/file.rb`.

## Stylesheets

`app/assets/stylesheets/application.css` is the only stylesheet served: Propshaft doesn't
process `@import`, and the layout links only `application`. `base/`, `layouts/`,
`components/` and `people.css` under `app/assets/stylesheets/` are dead copies with diverging
rules (e.g. an unused `--color-accent: #4f46e5`, shadowed by `application.css`'s `#b07d56`).
Editing them changes nothing. All CSS goes in `application.css`, and no new stylesheet files.

## Buttons

- Classes: `btn btn-primary`, `btn btn-secondary`, `btn btn-danger`, `btn btn-primary-action`.
  Each role has its own colour (since the Personal/Professional themes, 2026-12): Save/submit
  and Write/Create/Add `btn-primary` / `btn-primary-action` (`--color-primary`), Back/Edit/Cancel
  `btn-secondary` (`--color-btn-secondary-*`, pale in Personal, graphite in Professional), Delete
  `btn-danger` (`--color-btn-danger-*`, red). Pick the class by the button's role, not its look.
- Colours: every colour is a token in `application.css` (`:root` = Personal, light;
  `[data-theme="professional"]` inside `@media screen` = Professional, dark). Never write a
  colour value in a rule; add a token to both blocks. `spec/assets/theme_tokens_spec.rb` fails
  otherwise, and checks contrast. `<body data-theme>` comes from `ThemeHelper#app_theme`
  (`AppCatalog`'s category for the page's `@left_nav_section`).
- Labels in title case, every word including "And", "By", "A" ("Download People And Events",
  "Write A Recipe").
- A button to an index or parent page is plain `Back`, never "Back to X", with the
  `arrow-left` icon (`app/views/events/show.html.erb`). Where the reader may have come from
  several pages, point it at `return_to_or(fallback)` (`references/controllers.md`, ReturnTo).
- Icon first, 16px: `<%= lucide_icon("pencil", size: 16) %> Edit Event`.
- An actions row is a `.show-panel.show-panel--actions` div, buttons separated by
  `<span class="btn-divider">|</span>` (`app/views/dossier/reference_data/show.html.erb`).
- Show a write button only when Policy allows it (`@policy.can_update?`,
  `Policy.new(current_user, :recipes).can_create?`).
- Delete asks first with `data: { turbo_confirm: "Delete X? This cannot be undone." }` on the
  `button_to`. The global Confirm Dialog (`app/views/shared/_confirm_dialog.html.erb`, in the
  layout) takes over `turbo_confirm`; don't build another.

## Left nav

`app/views/layouts/_left_nav.html.erb`. Every app section has the same two-level shape: a
`.left-nav-h2` wraps one or more `.left-nav-h3` groups.

```
VIEWS (h2)
  [App Name] (h3)              → the app's landing page
  [App-specific group(s)] (h3) → e.g. Occasions: "Events", "People"; Chronicle: "Blog Posts"
  My [Items] (h3)              → "My Published X" / "My Draft X", signed-in users only; omit if N/A
  Reference Data (h3)          → same header name in every app; link text is app-specific
ACTIONS (h2, content creators and above)
  New (h3)                     → Write for long-form content (Blog Post, Recipe), Create for
                                 entities (Person, Event), Add for reference data
  Import & Export (h3)         → nested here, not its own h2; omit if the app has nothing to
                                 import or export
DOCUMENTATION (h2)
  How To (h3)
    User Guide
```

- Each link: `link_to path, **left_nav_link_attrs(path)` (`ApplicationHelper`) with a 15px Lucide
  icon and a `<span>` label in title case. The helper adds `left-nav-link`, plus
  `left-nav-link--active` and `aria-current="page"` on the exact page the link goes to (Snag #7).
  A link with parameters (My Published Recipes) matches them too; a plain link to the page those
  links share (Filter Recipes) passes them as `yields_to:` so only one is lit.
- A page for signed-in users only goes inside the `<% if current_user %>` block of its group
  (Cookbook's "My Recipes" h3 is one).
- A link that fits no group (Chronicle's admin-only "Deleted Posts") sits loose under its h2
  rather than in an ill-fitting h3.
- The verbs in existing links drift (Occasions says "Create Event Type", Dossier says "Create A
  CV Variant"). New links follow the rule; don't rename old ones in the same change.
- h3 headers carry a `data-testid` (`left-nav-<group>-h3`) that specs use.

## Page sizing (New, Show, Edit)

Every resource is either normal data (Person, Event, Blog Post, Recipe, Dossier's own records)
or reference data (Event Type, Social Media Platform, Blog Category, Cuisine, Food Type,
Language, Dossier reference data: the set under a left nav "Reference Data" header).
- Forms: `.resource-form` alone is narrow (1120px, centred), for reference data. Normal data
  adds `.resource-form--wide`: `form_with model: x, class: "resource-form resource-form--wide"`.
- Show pages: full width by default (`.show-panel`s unwrapped) for normal data. Reference data
  wraps its `.show-panel`s in `<div class="page-content--half">` to match its form width.
- A list page (index, My X, Deleted X) is full width.

## Page structure

- A `.page-header` with `.page-header__top` and an `h1.page-title`
  (`app/views/events/index.html.erb`).
- Content in `.show-panel` divs, each section a `.show-panel__section` with an
  `h2.show-panel__heading`; label/value rows as `.show-meta-row` / `.show-meta-cell`.
- Form errors: `.form-errors` with `data-testid="form-errors"`, as in
  `app/views/dossier/reference_data/_form.html.erb`.
- `data-testid` on anything a spec finds.

## Shared partials (`app/views/shared/`)

| Partial | For |
|---|---|
| `_toast.html.erb`, `_toasts.html.erb` | Rendered by the layout from `flash`; set flash via Toastable, never render these yourself |
| `_confirm_dialog.html.erb` | In the layout; triggered by `turbo_confirm` |
| `_popup.html.erb` | A modal with a close button; content in the block (`popup` Stimulus controller) |
| `_info_tip.html.erb` | An info icon with hover/focus text; locals `text`, `testid` |
| `_comments_panel.html.erb` | Comment threads under a Commentable; local `commentable` |
| `_reactions_panel.html.erb`, `_reactions_score.html.erb`, `_reactions_breakdown.html.erb` | Likes on a Likeable |
| `_audit_info.html.erb` | Created by / updated by, for Auditable records |
| `_flag_badge.html.erb` | A Flaggable's emoji with its badge |
| `_markdown_editor.html.erb` | The Markdown body editor |
| `_app_landing.html.erb` | An app's landing page with its hero image |
| `browse/` | The Browse drill-down (`references/controllers.md`) |

Dossier's own shared partials are in `app/views/dossier/shared/` (`_date_fields.html.erb`,
`_field.html.erb`, `_form_errors.html.erb`, `_skill_fields.html.erb`).
