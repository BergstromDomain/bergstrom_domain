# CHANGE

* Title: Chronicle's names, left nav and landing text agree with the app; My Posts include co-written posts; an edit keeps a post published
* App: Blog_Posts
* Source: Nik (Chronicle_ToDos.md, imported as Snags #46-#52) and Review: n-plus-one-hunter (Snag #171)
* Changes: `docs/context-prompts/archive/` Chronicle plan (PR #60), Likes rewrite (PR #73), Filter (Browse/Filter PRs)
* Size: Medium: one PR
* Status: Done (agreed by Nik 2026-12-27: Q1 Yes, Q2 Option A, Q3 the proposed order, Q4 Yes)
* Done in: PR #229

**Done 2026-12-27 (PR #229).**

A Change alters behaviour that was designed and built on purpose; nothing is broken (that's a
Defect). File it as `active/<Brand>_Change_<Name>.md`; when done, add `**Done YYYY-MM-DD (PR #N).**`
and move it to `archive/`.

---

## Today
1. **#46:** Filter Blog Posts calls the reaction score "Smiles": the column header and sort (`app/views/blog_posts/filter.html.erb:108`, `app/helpers/blog_posts_helper.rb:10`, `BlogPostsController::FILTER_SORT_COLUMNS`), the `smiles` field of SQL mode (`app/services/blog_post_filter.rb:11,26`) and the User Guide (`docs/user-guide/chronicle/02_reading_blog_posts.md:45`). Browse and Cookbook say "Reactions".
2. **#47:** Deleted Posts sits under the "New" heading in Chronicle's Actions (`app/views/layouts/_left_nav.html.erb`, after Create A Blog Category).
3. **#48:** Filter's columns are Category, Subject, Topic, Title, Summary, Author, Created, Published, Smiles.
4. **#49:** My Published Posts and My Draft Posts are Filter with `author_id` (`_left_nav.html.erb:246-254`); `BlogPostFilterable#basic_filter_params` turns it into the main author's name, matched against `post.user` only, so co-written posts are missing. Filter's Author list also offers only main authors.
5. **#50:** Chronicle Settings' Start Page says "My Unpublished Posts" (`app/views/settings/chronicle_settings.html.erb:39`); the left nav says "My Draft Posts".
6. **#51:** the landing page promises "videos, tables, links, and embedded documents" (`app/views/pages/chronicle.html.erb:16-17`); the editor does text, images and links.
7. **#52:** `BlogPostsController#update` merges `published_at: nil`, so any edit unpublishes a post; Cookbook keeps an edited recipe published. The User Guide says so (`03_writing_a_blog_post.md:25`).
8. **#171:** Browse Blog Posts uses `with_attached_blog_image` (`blog_posts_controller.rb:21`), which also loads each blob's variant records and preview image the cards never use.

## Wanted
1. "Reactions" everywhere: header, sort (`sort=reactions`; an old `sort=smiles` link still sorts by it), SQL mode field `reactions` with `smiles` kept as an alias, the User Guide.
2. Deleted Posts loose under the Actions heading, before the New group (built: loose links come first, directly under the h2).
3. Columns: Title, Category, Subject, Topic, Author, Published, Reactions, Created; Summary leaves the table.
4. Filtering by an author (and so My Published / My Draft Posts) matches any of a post's authors; the Author list includes co-authors. The Author column still shows the main author. Built: a post's co-authors now also see it in lists whatever its classification (`BlogPost.visible_to_users`), as Policy already let them open it; the chosen author stays selected when none of their posts is visible.
5. "My Draft Posts" in Chronicle Settings (the stored value `my_unpublished_posts` stays, so saved settings keep working).
6. The landing text promises text, images and links.
7. An edit keeps a published post published, as in Cookbook; Unpublish is the way back to draft. User Guide updated.
8. Browse loads `blog_image_attachment: :blob` only, as Browse Recipes does, with a two-post guard that has images.

## Why
Clearing Chronicle's open items before the first deployment (Nik, 2026-12-27).

## What it touches
* Code: `filter.html.erb`, `blog_posts_helper.rb`, `blog_post_filter.rb`, `blog_post_filterable.rb`, `blog_posts_controller.rb`, `_left_nav.html.erb`, `chronicle_settings.html.erb`, `pages/chronicle.html.erb`.
* Specs whose expectations change on purpose: `spec/features/blog_posts/edit_blog_post_spec.rb:45` ("Reverts a published post to Draft after any edit" becomes "Keeps a published post published after an edit"); Filter specs naming Smiles, the Summary column or the column order.
* User Guide: `02_reading_blog_posts.md` (Reactions, the `reactions` field, author filter), `03_writing_a_blog_post.md` (editing keeps it published). Nik loads them with `bin/rails guide_pages:load[chronicle]`.
* Data: none.

## PERMISSIONS (only if a persona's access changes)
No persona gains or loses an action. #49 shows co-authors posts they can already read.

## Test cases
| ID | Section | Test | Persona | Expected | Level · file |
|---|---|---|---|---|---|
| C1 | Happy Path | Filter shows a Reactions column and sorts by it | Uno | header "Reactions"; `sort=reactions` orders by score | feature · spec/features/blog_posts/filter_blog_posts_spec.rb |
| C2 | Alternative Paths | SQL mode accepts `reactions >= 4` and still `smiles >= 4`; an old `sort=smiles` link sorts by reactions | Uno | same posts both ways | service · spec/services/blog_post_filter_spec.rb; request for the sort |
| C3 | Happy Path | Filter's columns are in the new order, without Summary | Uno | header cells in order | feature · filter_blog_posts_spec.rb |
| C4 | Happy Path | My Published Posts lists a published post Chris co-wrote with Charlie | Chris | the post listed | feature · filter_blog_posts_spec.rb |
| C5 | Alternative Paths | My Draft Posts lists a draft Chris co-wrote; the Author list offers Chris | Chris | listed; Chris in the Author select | feature · same |
| C6 | Negative Path | My Published Posts doesn't list a post Chris didn't write | Chris | not listed | feature · same |
| C7 | Happy Path | Deleted Posts sits under the Actions heading, not under New | Adam | outside the New group | feature · spec/features/layouts/left_nav_spec.rb |
| C8 | Happy Path | Chronicle Settings' Start Page offers "My Draft Posts" and saving it still works | Uno | label shown; preference saved as before | feature · spec/features/settings/chronicle_settings_spec.rb |
| C9 | Negative Path | The landing page doesn't promise videos, tables or embedded documents | Gary | none of those words | feature · spec/features/pages/chronicle_spec.rb |
| C10 | Happy Path | Keeps a published post published after an edit (replaces "Reverts … to Draft") | Charlie | still published; toast; draft posts still stay drafts | feature · edit_blog_post_spec.rb |
| C11 | Edge Cases | Browse Blog Posts with two posts that have images loads no variant records or previews | Uno | Bullet guard passes (fails before the fix) | request · spec/requests/eager_loading_spec.rb |

## Open questions
None: all answered in chat (2026-12-27).
