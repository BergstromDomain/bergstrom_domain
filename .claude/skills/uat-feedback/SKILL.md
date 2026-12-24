---
name: uat-feedback
description: Turns a manual-testing (UAT) session on bergstromdomain.com into one batch of fixes. Phase 1 reads the user's notes (docs/UAT_Results.md, docs/test-results/<app>/round-N.md, a pasted list, PASS/FAILED/BLOCKED/REWORK/TODO lines, Bullet "eager loading detected" traces), gives every item an ID, sorts it into Bug / Polish / Change / Perf / Needs you / No action, checks the code behind each one, asks numbered questions about anything unclear, plans commits by blast radius and app, writes the triage to docs/test-results/<app>/round-N.md, then stops for the user's OK. Phase 2 fixes the batch spec-first, one commit group at a time, writes "Fixed in <sha>" back, and hands over to ship-block. Use this whenever the user pastes or points at manual-testing findings, test observations, UAT results, "round N" notes, a list of things they found clicking through the app, or Bullet N+1 warnings, or says "here's my feedback", "I tested X", "fix these", even if they don't name this skill. Not for a single bug report with a failing spec (just fix it) or for CI failures (use ship-block).
---

# UAT Feedback

The user tests a finished feature by hand, writes everything down as one list, and hands it over in one go. They prefer this to reporting issues one at a time, because every fix runs the full check cycle (rspec, rubocop, brakeman, bundler-audit, importmap-audit) and a visual check. Batching only pays off if the batch is handled well:

- **Nothing gets lost.** Every line of the notes ends up as a finding with an ID and a status, including PASS lines and repeats.
- **Nothing gets invented.** New copy, colours, images and About-page text come from the user. Where the notes don't say exactly what they want, ask; don't guess.
- **Commits match risk.** Round 1 of Chronicle shipped as three commits (small fixes → layout restructure → editor swap) so each had its own revert point. Do the same.
- **A "missing feature" may already exist.** Round 1 vendored highlight.js before noticing the Markdown renderer already did syntax highlighting. Check the code and the libraries already in the Gemfile and importmap before adding anything.

The work runs in two phases with a stop in between:

1. **Triage:** read, split, classify, investigate, question, plan, write the round file. **Stop.**
2. **Fix:** after the user's OK and answers, fix group by group, spec first, then hand over to ship-block.

Work out the phase from the message. New notes are Phase 1. "OK", answers to the numbered questions, or "go ahead" after a triage is Phase 2.

## Ground rules

- **Never edit the user's notes file.** It is their record (often untracked, like `docs/UAT_Results.md`). The triage lives in a separate round file.
- **Don't touch the user's uncommitted docs.** Planning docs and ToDo docs under `docs/context-prompts/active/` are often untracked or modified as part of the user's own reorganisation. Propose ToDo entries in the round file; edit those docs only when the user says so.
- **Never switch the user's checkout.** If they are on another branch with uncommitted work, do Phase 2 in a worktree (`git worktree add <scratchpad>/uat-<app> -b <branch> origin/main`). Never `git stash`; the stash stack is shared by every worktree and session.
- **Ask questions as plain numbered text**, not with the multiple-choice question tool.
- **Report honestly.** A spec that couldn't run (the sandbox often has no test DB) is "not run", not "passed".

## Phase 1: Triage

### 1. Read everything

Read the whole notes file. The format is loose: headings by persona, app or page; bullets with tab-separated columns; a status word at the end of some lines; sub-bullets that either belong to the parent or are separate asks; pasted Bullet traces with call stacks. Also read the app's earlier rounds in `docs/test-results/<app>/` so a repeat of an old finding is recognised as one.

### 2. Map headings to apps

| Notes heading | App (commit prefix) | Round folder |
|---|---|---|
| Top Navbar, Footer, Home, About, Contact, Info, Sign In/Up, left nav (site-wide), User Guide | `Main` | `docs/test-results/main/` |
| Chronicle, Blog Posts | `Blog_Posts` | `docs/test-results/chronicle/` |
| Occasions, Events, People | `Event_Tracker` | `docs/test-results/occasions/` |
| Cookbook, Recipes | `Recipes` | `docs/test-results/cookbook/` |
| Dossier | `Dossier` | `docs/test-results/dossier/` |

The round number is one more than the highest `round-N.md` in that folder. One notes file can produce rounds for several apps; each app gets its own round file, branch and PR, because a commit has one app prefix.

### 3. Split into findings

- One finding per thing to change. A line asking for two changes is two findings.
- Sub-bullets that only list examples or detail (the Apps menu entries, the URLs of a link) belong to their parent.
- **Merge duplicates** and say so: the same ask written twice, the same request on Show and Edit pages ("Move the post image…" under both), the same Bullet trace pasted twice. One finding, every source line listed.
- Keep PASS lines as **No action** rows, so the round file shows what was tested and passed.
- ID: `<APP>-R<N>-<NN>`, with APP = `MAIN`, `CHR`, `OCC`, `CKB` or `DOS`, numbered in the order of the notes.

### 4. Classify

| Kind | Meaning | What happens |
|---|---|---|
| **Bug** | Something is broken or wrong compared with what was built: overlap, wrong order, an error message, a link to the wrong place, scroll jump, PDF layout broken. Give a severity: Blocker, Major, Minor or Cosmetic. | Regression spec first, then the fix. Blocker and Major also get a Defect doc. |
| **Polish** | Wording, labels, alignment, ordering or styling the user has specified exactly. | Fixed in this round. Specs updated where they assert the text. |
| **Change** | New behaviour or a design decision: new pages, new columns, filters, pagination, rewrites of logic. | Fixed in this round only if it is small and fully specified; otherwise written up as a ToDo entry for the app's planning doc. Say which. |
| **Perf** | Bullet "USE/AVOID eager loading detected" traces. | Handed to the `n-plus-one-hunter` subagent (step 5). Only CONFIRMED call sites are fixed, each with a guard example that fails first; NOT PROVEN ones get the guard example only. |
| **Needs you** | Something only the user can supply or do: images, personal text (About page, home page copy), registering an email address, content decisions. | Listed for the user; not fixed. |
| **No action** | PASS, BLOCKED (say what blocks it), or a remark with nothing to change. | Recorded only. |

REWORK lines are usually **Needs you** (content) or **Change** (design); FAILED lines are usually **Bug**; TODO lines are usually **Needs you** or **Change**. Read the text; the status word is a hint, not the answer.

### 5. Investigate each finding

For every Bug, Polish, Change and Perf finding, find the code: `grep` the label text, the route, the view, the CSS class. Put the file(s) in the row. For a Bug, say the likely cause in one line. Check that it isn't already fixed on `origin/main`.

For **Bullet traces**, don't judge them by reading alone: hand them to the **`n-plus-one-hunter`** subagent with scope `traces`, pasting every trace verbatim (title, `Model => [...]` line, suggestion and call stack) with the finding ID you gave it. It reproduces each one in `BULLET_REPORT` mode and returns one block per call site with a status. Its rules, in short: `USE` is an N+1 and the fix goes on the query, not the view; `AVOID` is never fixed by removing an `includes` until every caller of the query has been checked; old line numbers are matched by method or template; traces with the same call site are one finding, even across apps; one record can't show an N+1. Copy into each Perf row:
- the hunter's **status** (CONFIRMED / STALE / FALSE ALARM / NOT REPRODUCED / NOT PROVEN) and the query's file:line;
- for CONFIRMED, its proposal and guard example: this becomes the Perf commit group;
- for NOT PROVEN, its guard example: the Perf group writes it first (Phase 2 step 3);
- STALE, FALSE ALARM and NOT REPRODUCED become **No action**, with the hunter's reason (the other caller for a false alarm).

Keep the merge note on the row when several pasted traces became one call site, and name the other apps a shared fix covers. The hunter runs specs on the shared test DB, so don't run any spec yourself while it works. If the agent type isn't registered in this session, give a general-purpose agent `.claude/agents/n-plus-one-hunter.md` as its instructions and say so in the reply.

A change that is site-wide by intent (a colour or style token in `application.css`, the top nav, the footer, layout) goes in the `Main` round, even when it was noticed in one app: "change the terracotta font across the site" is Main. A fix in a shared component (a `shared/` partial, a concern) for a problem found in one app belongs to that app's round, and its commit message names the other apps it also changes. Keep findings that only touch another app (for example a Cookbook note in Chronicle notes) in that app's own round.

### 6. Ask

Number the questions, one per unclear finding, and give a recommended default with each so the user can answer "OK" to all. Ask when the answer changes the code:
- "Change the terracotta font": to which colour, and only the font or also the links and buttons?
- "Increase the number of characters by 25%": of what number? Say what the code uses now (e.g. 200 → 250).
- "Rewrite the text X and write something about Y": propose the exact new sentence and ask for approval.

Don't ask about things the notes already settle, and don't ask about **Needs you** items; just list them.

### 7. Plan commit groups

Per app, order groups from lowest to highest risk, and keep each group to one theme so it can be reverted alone. Typical shape:

1. Copy, labels and alignment (Polish).
2. Bugs with their regression specs.
3. Perf (Bullet) fixes.
4. One group per larger Change that is done in this round.

Draft each commit message: `<App>: <type>: <description>`, one space after each colon (`fix` for Bugs, `style` or `fix` for Polish, `perf` for Perf, `feat` for Changes).

### 8. Write the round file

Create `docs/test-results/<app>/round-N.md` for each app in the batch. Use the template in `references/round-template.md`. It holds the source, the findings table, the questions, the commit groups, the Needs you list and the proposed ToDo entries.

### 9. Reply and stop

Reply with:
- the round file path(s);
- counts by kind, per app;
- the commit groups with their messages;
- the numbered questions with defaults;
- the **Needs you** list;
- the Changes you propose to defer to the planning doc.

End with: "Reply OK (or with answers) and I'll fix the batch." Then stop. Don't write code, specs or branches in Phase 1.

## Phase 2: Fix

1. **Update the round file** with the user's answers: each question gets its answer, each affected finding its final decision.
2. **Branch per app**, from `origin/main`: `fix/<app>-uat-round-<N>` (e.g. `fix/chronicle-uat-round-3`). Use a worktree if the user's checkout is busy (see Ground rules). Commit the round file first: `<App>: docs: triage UAT round <N>`.
3. **For each commit group, in order:**
   - Write or adjust the specs first and see them fail (Red). Follow the repo's four-section spec layout and the named personas. Every Bug gets a regression spec that fails before the fix.
   - **Perf group:** for each CONFIRMED call site, add the hunter's guard example to `spec/requests/eager_loading_spec.rb` (two or more records, `without_n_plus_one_queries`) and see it fail with `Bullet::Notification::UnoptimizedQueryError`; then make the proposed query change and see it pass. For each NOT PROVEN call site, write the guard example first: if it fails, the call site is confirmed, so fix it the same way; if it passes, keep it as a guard and change no query. Never remove an `includes` on an AVOID alone. After the group, run the hunter again with scope `traces` on the same call sites and record its status in the round file: every fixed one should come back STALE (fix already there) or NOT REPRODUCED.
   - Fix (Green), then tidy (Refactor).
   - Run the specs for the touched files and `bin/rubocop` on them. Run the full checks before the last commit; ship-block runs them again.
   - Stage files by name and commit with the drafted message.
   - Fill in the findings' Status (`Fixed`) and `Fixed in` (short SHA) in the round file, and commit that with the group or at the end.
4. **Defect log and Defect docs:** add a row to `docs/defect-log.md` for every Bug fixed in this batch (Source `Manual`, Found in `docs/test-results/<app>/round-N.md` <ID>, Fixed in the short SHA; the round file stays the detailed record). A Blocker or Major Bug that is **not** fixed in this batch gets a Defect doc instead: `docs/context-prompts/active/<Brand>_Defect_<Name>.md` from `docs/context-prompts/templates/Defect_-_TEMPLATE.md`, Source `Manual testing`, linked from the round file. Don't write Defect docs for Bugs you fixed: once fixed, a Defect doc is deleted anyway (`docs/context-prompts/README.md`).
5. **Report what stays open to Snag**, one snag each, as in `.claude/skills/ship-block/references/report-to-snag.md`: each deferred Change (kind `new_feature`), each **Needs you** item (kind `other`), and each Bug not fixed in this batch (kind `bug`, priority from its severity). Write the Snag number against the finding in the round file. A deferred Change also goes in the planning doc if the user said so.
6. **Hand over to ship-block** for the CI checks, the manual checklist, the push and the PR text. The manual checklist should walk the round's findings by ID, persona by persona, so the user can re-test exactly what they reported.

If something turns out bigger or different mid-fix (a library already does it, a fix touches far more than planned), fix the plan, record it in the round file, and mention it in the hand-over rather than stopping to ask, unless it changes what the user will see.
