# TASK
* Plan the development of a Test Results dashboard for BergstromDomain using Grafana and Prometheus.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this feature needs an exception to any of these.

---

# FEATURE DESCRIPTION
* First task is to refactor existing spec/features files and make them consistent
  * Example:	'events_by_week_spec.rb'
  * Code:	RSpec.describe "Events By Week", type: :feature do	
  * Comment:	Ensure that "Events By Week" matches "events_by_week_spec.rb", i.e Title case words (excluding 'spec')

  * Code:	# 1) Happy Path ─────────────────────────────────────────────────────────────
  * Comment: 	Include 'Happy Path' comment line

  * Code:	describe "Happy Path" do
  * Comment:	Include Happy Path describe block

  * Use the names from spec/support/authentication_helpers.rb
  * Code:	context "When 'Gary Guest' visits 'Events By Week' with no date param" do
  * Comment:	Indicate the user (within 'quotes') which is used for the test
  * Comment:	Indicate actual name of pages/buttons etc (within 'quotes')
  * Comment: 	Start each test with a capital letter - Making the test report consistent

  * Code:	# 2) Negative Path ──────────────────────────────────────────────────────────
  * Comment: 	Include 'Negative Path' comment line

  * Code:	describe "Negative Path" do
  * Comment:	Include Negative Path describe block

  * Code:	# 3) Alternative Paths ──────────────────────────────────────────────────────────
  * Comment: 	Include 'Alternative Paths' comment line

  * Code:	describe "Alternative Paths" do
  * Comment:	Include Alternative Paths describe block

  * Code:	# 4) Edge Cases ──────────────────────────────────────────────────────────
  * Comment: 	Include 'Edge Cases' comment line

  * Code:	describe "Edge Cases" do
  * Comment:	Include Edge Cases describe block


* Second task is to refactor existing spec/model files and make them consistent
Similar to above

  # ── Database Columns ──────────────────────────────────────────────────────
  describe "Database Columns" do

  # ── Associations ──────────────────────────────────────────────────────────
  describe "Associations" do

 # ── Validations ──────────────────────────────────────────────────────────
  describe "Validations" do
    # 1) Happy Path ───────────────────────────────────────────────────────────
    describe "Happy Path" do

    # 2) Negative Path ────────────────────────────────────────────────────────
    describe "Negative Path" do

    # 3) Alternative Paths ─────────────────────────────────────────────────────
    describe "Alternative Paths" do

   # 4) Edge Cases ───────────────────────────────────────────────────────────
    describe "Edge Cases" do

 # ── FriendlyId ────────────────────────────────────────────────────────────
  describe "FriendlyId" do

  # ── Cascade Behaviour ─────────────────────────────────────────────────────
  describe "Cascade Behaviour" do

* Third task is to refactor existing spec/requests files and make them consistent
Similar to above

* Forth task is to refactor existing spec/services files and make them consistent
Similar to above

* Fifth task is to refactor existing spec/views files and make them consistent
Similar to above

* **Status: Blocks 1–5 (all spec-consistency refactors) are DONE, one commit each, all confirmed:**
  * `5bc836b` — Block 1, spec/features (76 files)
  * `4597d66` — Block 2, spec/models (21 files)
  * `8bc880d` — Block 3, spec/requests (6 files)
  * `b6acd47` — Block 4, spec/services (7 files)
  * `35c188c` — Block 5, spec/views (5 files)
  * Full non-feature suite: 716 examples, 0 failures. Full feature suite: 950 examples, 0 failures. Brakeman/bundler-audit clean throughout.
  * Two test-coverage gaps surfaced during this work are logged under DEFERRED below (not fixed — out of scope for a structural refactor).

* The next big block is to use Prometheus and Grafana to track RSpec tests. This requires to use a Pushgateway
| Main branch                                                     	| Current Branch
| * Pie chart with tests results                      			| * Pie chart with tests results
    [# Passed, # Failed, # Pending, # Total]        			    [# Passed, # Failed, # Pending, # Total]
| * Pie chart with number of non-pending tests  			| * Pie chart with number of non-pending tests
    [Core, Chronicle app, Occasions app, ...]       			    [Core, Chronicle app, Occasions app, ...]

* Ability to group tests by spec type [Feature, Model, (Other)]
* Ability to group Feature tests by flow [Happy paths, Negative paths, Alternative paths, Edge cases]

* I've used Robot Framework in the past. Its reports allows you to drill down on the results, what options do we have from within Grafana?
Future state, record Feature tests and capture screenshots. Manual reviewing of video before merging PR — **deferred, logged under DEFERRED below.**

---

# GRAFANA / PROMETHEUS DASHBOARD — RESOLVED DESIGN (Block 6+)
*(Decisions locked in during design discussion, in the order they were resolved. This supersedes the original Pushgateway-based sketch above where they conflict.)*

1. **Timing**: build now, fully decoupled from PROD readiness (see `Deployment_-_PROD_Readiness.md` — no host/DB/monitoring stack exists yet for the app itself). This is dev/CI tooling, not application monitoring, and has no dependency on bergstromdomain.com being live.

2. **Hosting**: Grafana Cloud free tier. Always-on, reachable via HTTPS from both a local machine and GitHub Actions CI (CI runners are ephemeral and can't be pushed to from a laptop-only setup), no server to provision/patch/maintain.

3. **Push mechanism**: **not** a literal Pushgateway, and **not** raw Prometheus remote-write (protobuf+snappy — confirmed no maintained Ruby gem exists for this). Use Grafana Cloud's **InfluxDB Line Protocol HTTP endpoint** (`POST https://<stack>.grafana.net/api/v1/push/influx/write`, HTTP Basic Auth with a Metrics instance ID + Cloud Access Policy token scoped `metrics:write`). Plain text, POSTed via `Net::HTTP` — no gem, no binary protocol. One unverified detail: undocumented rate limits on that endpoint — worth confirming empirically once implemented, not a blocker for the design.

4. **Metric shape** — one line per unique (branch, source, app, spec_type, flow) combination per CI run:
   ```
   rspec_examples,branch=<>,source=<>,app=<>,spec_type=<>,flow=<> passed=<n>,failed=<n>,pending=<n>
   ```
   - `spec_type`: Feature / Model / Request / Service / View / Lib / Helper / Job — derived mechanically from the top-level spec directory (grew from the original 5 to 8 once Block 6e's audit turned up `spec/lib`, `spec/helpers`, `spec/jobs`).
   - `flow`: Happy Path / Negative Path / Alternative Paths / Edge Cases — derived from the example-group hierarchy now that Blocks 1–5 standardized this structure across all five original spec types, not just features. Not every example has one (e.g. `Policy`, method-named describes like `#can_read?`) — omitted when not applicable, not fabricated. **Superseded during Block 6c implementation**: rather than underscoring the tag value, `RspecMetrics::Pusher` applies proper Influx Line Protocol escaping (`Happy\ Path` on the wire) — escaping is wire-format only, so the value stored/shown in Grafana comes back as the natural `"Happy Path"` string, matching the spec files' own Title Case exactly with no permanent transformation.
   - `source`: always `ci` per decision #7 below (local pushing was ruled out) — kept as a tag anyway in case that's revisited later.
   - **`commit_sha` removed from this metric during Block 6e** (discovered while building the dashboard's delta panels): it's an unbounded label (every push has a different value), which Prometheus's own naming-best-practices docs flag as an anti-pattern — every push created a *permanent new series* instead of updating an existing one, so a "latest total for branch X" query silently summed every historical commit's data together (a real -3381 inflation bug caught live while building Row 0). `commit_sha` now lives only on a separate low-volume info metric, `rspec_metrics_build_info,branch=<>,commit_sha=<>,source=<> value=1`, pushed once per CI run rather than once per row — the standard Prometheus "info metric" pattern for keeping an unbounded identifier queryable without putting it on anything that gets aggregated. Old `rspec_examples_*` series still carrying `commit_sha` remain in Grafana Cloud until they age out (up to 14 days, the free-tier retention) — dashboard totals may still be inflated for existing branches until then.

5. **`app` tag**: stable internal identifiers (`Main`, `Event_Tracker`, `Blog_Posts`, ...) matching the existing `AppPermission`/commit-message enum — **not** display/brand names. Display translation (Occasions, Chronicle) happens only at the Grafana panel level (Value Mappings), so a future rebrand (like the already-happened Event_Tracker → Occasions one) never touches metrics data or the push script.

   Directory/file → app lookup table:
   - **Event_Tracker** (displays "Occasions"): `events`, `event_types`, `people`, `event`, `event_type`, `event_person`, `event_mute`, `event_type_mute`, `person_mute`, `events_mutes`, `event_types_mutes`, `people_mutes`, `social_media_platform*`, `person_social_media_account`, `manage_social_media_accounts`, `export_service`, `import_service`, `spec/features/export`, `spec/features/import`, `settings/occasions_settings_spec.rb`
   - **Blog_Posts** (displays "Chronicle"): `blog_posts`, `blog_categories`, `blog_category`, `blog_post`, `blog_post_author`, `comment`, `like`, `blog_post_export_service`, `blog_post_filter`, `jql/*`, `settings/chronicle_settings_spec.rb`
   - **Main** (cross-cutting): `auth`, `contacts`, `footer`, `system_admin`, `layouts`, `shared`, `app_permission`, `policy`, `user`, `user_app_setting`, `build_info_service`, `concerns/*`, `pages`, `settings/preferences_spec.rb`, `settings/edit_settings_spec.rb`, `settings/show_settings_spec.rb`
   - Note: `settings/` needs file-level overrides, not a directory-level default — most directories are one line, this one isn't.
   - Comments/Likes/JQL (Blog_Posts-only today) and Export/Import (Event_Tracker-only today) are planned to expand to other apps later — deliberately *not* designed around that yet, since the underlying models will need real structural changes first (e.g. `Comment` is currently `belongs_to :blog_post` directly, not polymorphic). When that happens, the natural pattern already exists: shared logic that gets extracted into a concern (see `Classifiable`/`Roleable`) lands in `spec/models/concerns/`, which already maps to `Main` — no special-casing needed today.

6. **Extraction**: a custom RSpec formatter walks the real example-group hierarchy via `example.example_group.ancestors` (structural, not string-parsing `full_description`) and writes an intermediate summary file (counts by spec_type/app/flow/status). A separate Rake task reads that file and does the HTTP push — decoupled, so a Grafana Cloud network hiccup can't affect the test run itself, and a result can be re-pushed or inspected without re-running the suite.

7. **Trigger scope**: CI only, full-suite runs only. Runs on GitHub Actions (push to main, and PR branches — matching the "Main branch vs. Current Branch" comparison from the original sketch), and **must push even when the suite fails** (`if: always()`-style step condition) — a failing run is exactly the data point this dashboard exists to show. No local pushing, no local credentials to manage.

8. **Retention**: Grafana Cloud free tier gives **14 days** metrics retention (confirmed directly from grafana.com/products/cloud/free-tier/ and grafana.com/pricing/, cross-checked — some third-party sources conflate this with Pro's 13-month figure). Free tier's 10,000 active-series cap is a non-issue at our label cardinality. Accepted as-is: 14 days covers the dashboard's actual ask (current branch vs. main, recent trend), and upgrading to Pro ($19/mo) later is a config/billing change, not an architecture change — no design work is wasted either way. No permanent local rollup being built alongside it.

9. **CI job structure**: confirmed against the real `.github/workflows/ci.yml` (not just CLAUDE.md's prose summary) — it already has exactly two rspec jobs, `test` (`spec/ --exclude-pattern "spec/features/**/*_spec.rb"`) and `system-test` (`spec/features/`), both triggering on `pull_request` (any branch) and `push` to `main`, which already matches "Main vs. Current Branch" without new triggers. Each job pushes its own spec_type slice independently (one added step per job, `if: always()`) rather than funnelling through a new combined job — the shared `branch`+`commit_sha` tags let Grafana combine both pushes naturally, so a third job/artifact-passing step would add real complexity for no benefit. One gotcha to remember at implementation time: on a `pull_request` event `github.ref_name` is the merge ref, not the real branch — use `${{ github.head_ref || github.ref_name }}` for the `branch` tag so it works on both `pull_request` and `push` events.

10. **Influx→Prometheus translation** (confirmed via Grafana Cloud docs, cross-checked with Mimir's own blog post): each Line Protocol field becomes its own Prometheus metric named `<measurement>_<field>`, with all tags carried over as labels on every resulting metric. So the one line pushed per (branch, commit, source, app, spec_type, flow) combination becomes three separate Prometheus series: `rspec_examples_passed{...}`, `rspec_examples_failed{...}`, `rspec_examples_pending{...}`. Only float64 is stored (the Influx `i` integer suffix is accepted but makes no practical difference). Ingestion auto-injects a `__proxy_source__="influx"` label on everything — harmless, just don't mistake it for something the push script added.

11. **Dashboard panel layout**, built on the metric names confirmed in #10 — **revised during Block 6e build** after realizing the original side-by-side pie charts force a mental subtraction for the actual PR-review use case ("did this PR add too few tests for its size, or silently skip 100 tests?"):
    - **Template variable** `$branch`: dropdown via `label_values(rspec_examples_passed, branch)`. The "Current Branch" column uses `$branch`; the "Main branch" column is hardcoded `branch="main"`.
    - **Correction to decision #5's "Grafana Value Mappings" wording**: that's not the right mechanism — Value Mappings remap a numeric *value* to text, not a label's text. The actual translation of `Event_Tracker`→"Occasions"/`Blog_Posts`→"Chronicle" happens via `label_replace()` chained directly in the PromQL (e.g. `label_replace(label_replace(<expr>, "app", "Occasions", "app", "Event_Tracker"), "app", "Chronicle", "app", "Blog_Posts")`) — lives in the query itself, nothing to misconfigure separately per panel.
    - **Row 0 — Delta headline** (new): two Stat panels, not pies — "Total Test Delta" (`sum(current branch total) − sum(main total)`) and "Pending Test Delta" (same, pending-only) — the two numbers that actually answer the PR-review question directly, instead of asking the viewer to subtract two side-by-side numbers themselves.
    - **Row 1 — Pass/Fail/Pending overview** (Main | $branch): pie chart per column, 3 instant queries, legends renamed Passed/Failed/Pending. Kept as pies since this is a proportion/shape comparison, not a delta question.
    - **Row 2 — By app**: **one diff table** (App | Main | Current Branch | Delta), replacing the two side-by-side pies entirely — a table naturally shows both branches and the delta in one panel.
    - **Row 3 — By spec_type**: same diff-table treatment as Row 2.
    - **Row 4 — By flow**: single stacked bar chart scoped to `$branch` only (not split Main | branch — the diagnostic value is "what's failing on what I'm working on now," not a comparison), covering every spec type that carries a flow tag.
    - **Build method**: interactive in the Grafana UI panel-by-panel (not hand-authored JSON) — Grafana's bar-chart data-shaping transform in particular wasn't something to risk getting exactly right blind. Export the finished dashboard's JSON and commit it once built, per the original "dashboard-as-code" intent.
    - **Query mechanics, both found live while building against the real dashboard**:
      - Plain instant queries (`sum(rspec_examples_passed{branch="main"})`) return "No data" — Prometheus instant queries only look back 5 minutes by default from the evaluation time, but our metrics arrive sporadically (only when CI runs), not on a steady scrape interval. Fix: wrap every metric in `last_over_time(...[<range>])`, which explicitly searches a wide window for the most recent sample instead of relying on the 5-minute staleness cutoff.
      - That range must be `$__range` (Grafana's built-in variable, expands to whatever the dashboard's time picker is currently set to), **not a hardcoded literal like `[7d]`** — a fixed literal is a second, easy-to-forget setting independent of the visible time-range picker, and data silently ages out of it even while the dashboard still displays (and the picker still says) a wider window. Every panel's queries use `[$__range]`.

---

# SCOPE
* Global 


---

# DESIGN GUIDELINES
- Text-only change; no new design tokens, components, or JS. N/A for Toast/Stimulus/accessibility guidelines.

---

# BEHAVIOUR SPEC
* No behavioural change — link `href`s, icons, and `data-testid`s are unchanged; only the visible `<span>` text inside five `.left-nav-link` elements changes.

---

# INTEGRATION / MIGRATION


---

# DEVELOPMENT BLOCKS
* Full suite green, coverage not regressed

## Blocks 1–5 (spec-consistency refactors) — DONE
* See the FEATURE DESCRIPTION status note and commit SHAs above.

## Block 6 (Grafana/Prometheus dashboard) — sub-blocks, per the resolved design above
* **6a — App-mapping lookup**: Ruby class mapping a spec file path → app identifier (decision #5's table). TDD, own spec file, self-contained — no external dependency, can start immediately.
* **6b — Custom RSpec formatter**: walks the example-group hierarchy (decision #6), derives spec_type/flow/app, accumulates counts, writes an intermediate summary file. TDD via unit-testing the pure derivation logic against mocked example groups, not a full RSpec-in-RSpec run.
* **6c — Push Rake task**: reads the summary file, builds Influx Line Protocol payload (decisions #3–4, #10), POSTs with Basic Auth. TDD with mocked HTTP — no real Grafana Cloud account needed yet.
* **6d — CI workflow wiring**: add the formatter flag to both `test`/`system-test` jobs' rspec steps (decision #9), add an `if: always()` push step to each, wire secrets. **Exception to TDD**: this is YAML, not RSpec-testable — verified by actually triggering CI and confirming data lands in Grafana Cloud. Requires a real Grafana Cloud account (instance ID + `metrics:write` Cloud Access Policy token) — something only the user can create, not something this session can set up.
* **6e — Grafana dashboard build — DONE**: all 5 rows built interactively in the Grafana UI (Delta Headline, Pass/Fail/Pending, Tests by App, Tests by Spec Type, Tests by Flow), verified against real pushed data, JSON exported and committed at `grafana/dashboards/test_results_dashboard.json`. **Exception to TDD**: verified by looking at the rendered dashboard, not by an RSpec spec.
  * Real issues found and fixed live during the build (beyond the `commit_sha` schema fix already covered under decision #4):
    * Plain instant queries return "No data" for sporadic (CI-only) pushes — Prometheus's 5-minute default staleness window doesn't find a sample. Fixed with `last_over_time(...[$__range])` everywhere.
    * A hardcoded range literal (`[7d]`) instead of `$__range` is a second, easy-to-forget setting independent of the visible time-range picker — data silently ages out of it even while the dashboard still displays a wider window. Every panel uses `$__range`.
    * `$__range` wide enough to reliably find data also widens enough to recapture old `commit_sha`-polluted series for a frequently-pushed branch like `main`. Fixed by adding an explicit `commit_sha=""` label matcher to every `rspec_examples_*` query — matches only the label-absent (post-fix) series, permanently excluding old polluted ones regardless of window width, no need to wait for retention.
    * Grafana's Prometheus query editor needs **Format: Table** (not the default Time series) before a label like `app`/`spec_type`/`flow` becomes an actual joinable column — with Time series format each distinct label value becomes its own field/column instead. Needed on every Table and Bar chart panel's queries.
    * The "Organize fields by name" transform requires a single merged frame — needs a "Join by field" transformation before it in the list (transforms apply in order), even on the bar chart panel, which auto-renders multi-frame data fine but can't be renamed without the join first.

---

# DEFINITION OF DONE (per block)
* Spec covers Happy / Negative / Alternative / Edge cases
* Red → Green → Refactor followed; full suite green, coverage not regressed
* RuboCop and Brakeman clean; bundler-audit clean
* Commit(s) follow `<App>: <type>: <description>` format
* All retrofitted call sites verified, old pattern fully removed (no dual implementations left behind)
* Confirmed with me before moving to the next block

---

# DEFERRED / PHASE 2
*(Log things explicitly instead of burying "add later" notes in prose.)*
* Applying this same title-case rule to Docket/Cookbook/Gallery's left nav sections once those apps are built
* Robot Framework-style per-test drill-down and video/screenshot capture for feature specs, with manual review before merging a PR — raised as a question during initial planning, explicitly deferred, not part of Block 6.
* **Coverage gap found during Block 2 (spec/models refactor):** `spec/models/user_spec.rb`'s `Validations` section is an empty placeholder with no test code, despite `User` having real validations (`email_address`, `first_name`, `last_name`, `status` presence — `app/models/user.rb:34-39`) that are completely untested. Needs a proper Happy/Negative/Alternative/Edge Validations block written.
* **Coverage gap found during Block 2 (spec/models refactor):** `EventPerson#destroy_event_if_no_people_remain` (the documented invariant that destroying the last `EventPerson` for an `Event` destroys the `Event` itself — see CLAUDE.md) has zero spec coverage anywhere in `spec/models/event_person_spec.rb` or elsewhere in the suite. Needs a Cascade Behaviour section added.

# OPEN QUESTIONS
*(Running log of unresolved design questions raised during planning.)*
* None outstanding — the Grafana/Prometheus design (decisions 1–11 above) is fully resolved. Next step is turning this into actual DEVELOPMENT BLOCKS for Block 6 implementation.
* Robot Framework-style drill-down/screenshot capture — explicitly deferred to a future phase (see DEFERRED below), not part of this block.
