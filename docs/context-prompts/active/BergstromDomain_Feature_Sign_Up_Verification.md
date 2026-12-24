# TASK
* Plan the development of a **Sign-up: email verification and account status** feature, Global (shared across BergstromDomain). Closes Snag #1 ("PENDING, must be done before publishing: finish the sign-up process") and the deployment readiness items S5, S6, E1, E2 and E3 (`BergstromDomain_Deployment_Readiness.md`).
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. No exceptions needed. Commit prefix: `Main`.
* Separate on purpose: `User#full_name` stays in `BergstromDomain_Feature_Sign_Up.md` (display only, no behaviour change).

> A blank `A:` line under a question means "take the default".

---

# FEATURE DESCRIPTION
From Gary Guest's side, once built:
1. Gary fills in **Sign Up** (`/sign_up`). His account is created as `pending`, and he's told to check his inbox.
2. An email from `no-reply@bergstromdomain.com` arrives with a **Verify Email** link (valid 24 hours, see Q-B3).
3. Gary clicks it: his email is marked verified, and the page tells him a system admin will now review his request.
4. Every System Admin gets an email saying a new sign-up is waiting (see Q-B1 for when).
5. Until approved, **Sign In** refuses Gary with a message that fits his state: "verify your email first" (with a way to resend it, see Q-B2), "waiting for approval", or, for Sue Suspended, "your account is suspended". The message only appears after the right password.
6. Sam SysAdmin opens the user in **System Admin › Users**: it shows whether the email is verified, and **Approve** stays disabled until it is (decision 2026-12-22). Sam approves; Gary gets the existing "approved" email and can sign in.
7. If Sam suspends a signed-in user, that user's sessions end at once.
8. Later, in **Settings**, **Verify Email** really sends the email, and changing the email address sends a verification to the new address.
9. A pending user can reset their password (decision 2026-12-22); the reset doesn't sign them in.

---

# SCOPE
* Global: Core pages (sign-up, sign-in, password reset, Settings, System Admin › Users) and mail delivery.
* **Existing pattern audit:**
  * `email_verified_at` exists (`db/structure.sql:2103`) and is already shown in Settings: icon `app/views/settings/show.html.erb:36-44`, **Verify Email** button `:46-55`. Changing the email clears it: `app/controllers/settings_controller.rb:18-20`. **No migration needed.**
  * The **Verify Email** button is a stub: `SettingsController#resend_verification` (`app/controllers/settings_controller.rb:52-54`) only redirects with "Verification email sent."
  * The sign-up page already promises verification: `app/views/registrations/new.html.erb:24`. The mailer call is a TODO: `app/controllers/registrations_controller.rb:20`.
  * Sign-in never checks status: `app/controllers/sessions_controller.rb:9`, `start_new_session_for` `app/controllers/concerns/authentication.rb:93-98`, `find_session_by_cookie` `:34-36`.
  * Token pattern to copy: password reset (`app/controllers/passwords_controller.rb`, `User.find_by_password_reset_token!`, rescue `ActiveSupport::MessageVerifier::InvalidSignature`, `rate_limit`, "if a user with that email address exists" wording). Email verification uses Rails' `generates_token_for` the same way.
  * Mailer pattern: `UserMailer` (`approved`, `rejected`, `suspended`) sent with `deliver_later` from `app/controllers/system_admin/users_controller.rb:19,32,39`. Spec: `spec/mailers/user_mailer_spec.rb`.
  * Sender is still the generator default: `app/mailers/application_mailer.rb:2` (`from@example.com`). Production's link host is `example.com` and SMTP is commented out: `config/environments/production.rb:61-67`. Development has no delivery method and `raise_delivery_errors = false` (`config/environments/development.rb:35`), so emails fail without an error.
  * Approve button: `app/views/system_admin/users/show.html.erb:103-109` (pending users only).
  * Self-suspend in Settings (`SettingsController#destroy`) already ends the session; that stays.
* Touches: `User`, `RegistrationsController`, `SessionsController`, `Authentication`, `PasswordsController` (behaviour check only), `SettingsController`, `SystemAdmin::UsersController`, `UserMailer`, `ApplicationMailer`, a new `EmailVerificationsController`, the sign-in, sign-up and System Admin views, `config/environments/*`, `config/credentials`, `Gemfile`, `.github/workflows/`, User Guide Chapter 2.
* Excluded: Social sign-in, two-factor, the sign-up form's fields (unchanged), `User#full_name`.

---

# DESIGN GUIDELINES
- Existing tokens and components only. Flash messages go through the Toast component (`Toastable`).
- Emails: HTML and text parts like `app/views/user_mailer/approved.*`, plain wording, the link as a button and as a plain URL underneath.
- Buttons: **Verify Email**, **Resend Verification Email**, **Approve** (disabled state with a `title` explaining "Email not verified yet"). Title case, existing `btn` classes.
- Refusal messages after the correct password only; a wrong password keeps today's "Try another email address or password." so the form doesn't reveal which addresses have accounts.
- Accessibility: the disabled Approve button keeps a visible reason next to it, not only a tooltip.
- Fixes Snag #33 on the way: `.email-unverified` uses `var(--color-error)`, which neither theme defines.

---

# BEHAVIOUR SPEC

**Account states** (`User#status` × `email_verified_at`):

| State | Sign in | Message on correct password |
|---|---|---|
| pending, not verified | ✘ | "Please verify your email address first." + resend (Q-B2) |
| pending, verified | ✘ | "Your request is waiting for a system admin's approval." |
| active (verified or not) | ✔ | n/a |
| suspended | ✘ | "Your account is suspended." |

* **Verification token:** `generates_token_for :email_verification, expires_in: 24.hours { email_address }`. The token stops working when the email address changes. No new column.
* **Verify link** `GET /verify_email/:token` (public): sets `email_verified_at` and shows a result page (not a redirect to sign-in, since a pending user can't sign in). Expired or tampered link: "This link is invalid or has expired" with the resend option. Already verified: says so, changes nothing.
  * Proposal: the GET verifies directly, with no confirm button. Mail scanners that open links in advance would verify the address, which is acceptable: it still proves the mailbox received the email.
* **Sign-in:** refused per the table above; no session is created.
* **Open sessions:** a session whose user isn't `active` stops working on the next request (the user is signed out and sent to sign-in). `suspend` also deletes the user's sessions straight away.
* **Approve:** refused on the server too when the email isn't verified (alert, no change), not only a disabled button.
* **System Admin notification:** one email per System Admin (`User.system_admin.active`), sent once per user (see Q-B1 for the moment).
* **Password reset for pending users:** works as today; after the reset they land on sign-in and get the pending message. Suspended users can reset too (Q-P1 Option A); they're still refused at sign-in.
* **Settings, email change:** clears `email_verified_at` (as today) and sends a verification email to the new address.
* **Rate limits** (Proposal): sign-up 5 per hour per IP; resend 3 per 15 minutes; both like `PasswordsController`'s `rate_limit`.
* **Mail delivery:**
  * Production: Postmark through its HTTPS API (`postmark-rails`, `delivery_method = :postmark`), API token in production credentials (`postmark.api_token`). The API avoids SMTP ports, which DigitalOcean blocks. Sender `no-reply@bergstromdomain.com`. `default_url_options = { host: "bergstromdomain.com", protocol: "https" }`.
  * Development: `letter_opener_web` (development group only), inbox at `/letter_opener`, emails stored under `tmp/`. Mailer previews under `spec/mailers/previews/` build their own example.com users, never `User.first`.
  * Test: `:test`, as today.
* **Existing accounts:** no backfill. Active users without a verified email stay active and see the "not verified" icon (Proposal; production starts with no users).
* Edge cases: verify link clicked twice; link clicked after the email was changed in Settings; link for a user who was rejected (removed) meanwhile; a suspended user clicks an old link (verifies, still can't sign in); sign-up when no System Admin exists (no notification, no error); mail delivery fails (the job retries; sign-up still succeeds).

### Data model
* No migration. `User` gains `generates_token_for :email_verification` and `verified?` (`email_verified_at.present?`), `verify_email!`. Factory: `:verified` trait (Proposal: personas other than Pat stay unverified by default, so no existing spec changes).

---

# PERMISSIONS
✔ allowed, ✘ refused. "Today" from the persona-permission-auditor (2026-12-22).

| Action (controller#action) | Gary Guest | Pat Pending | Sue Suspended | Uno User | Ulrika User | Charlie CC (owner) | Chris CC | Curtis CC | Adam Admin | Sam SysAdmin | Guard | Today |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sessions#create (sign in) | ✘ no account | ✘ | ✘ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | public + status check | public, credentials only (`sessions_controller.rb:10`): Pat and Sue ✔ like Uno; no Pat/Sue spec |
| any signed-in page (resume session) | ✘ | ✘ | ✘ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | sign-in + status check | sign-in = a Session row exists (`authentication.rb:30-36`); no status check anywhere: Pat and Sue ✔ |
| registrations#create (sign up) | ✔ | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | public, rate-limited | public (`registrations_controller.rb:3`), saves as pending (`:11`); a signed-in user can submit it too; no rate limit |
| email_verifications#show (verify link) | ✔ with a valid token | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | public, token | new |
| email_verifications#new (Resend page) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | public | new (Block 3) |
| email_verifications#create (resend, Q-B2) | ✔ | ✔ | ✔ (Q-P1) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | public, rate-limited | new |
| settings#resend_verification | ✘ | ✘ | ✘ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | sign-in | sign-in (`settings_controller.rb:4`); sends nothing (`:52-54`); spec checks the flash only (`show_settings_spec.rb:65`) |
| passwords#create/update (reset) | ✔ | ✔ | ✔ (Q-P1) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | public, token | public + reset token; mails any status (`passwords_controller.rb:11-12`); update ends all sessions (`:23`) |
| system_admin/users#approve | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✔ verified users only | require_system_admin! + verified | require_system_admin! (`system_admin/base_controller.rb:4`): Sam only; no verified check; refused specs for Gary only |
| system_admin/users#suspend | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✔ (+ ends sessions) | require_system_admin! | require_system_admin!: Sam only; sessions are NOT ended (`users_controller.rb:38`); no refused specs |

* AppPermission overrides: none of these rows depend on them.
* Classification: n/a.
* Refusal behaviour: sign-in refusals stay on the sign-in page with the state's message; a refused open session is ended and redirected to sign-in; an unverified Approve redirects back to the user's page with an alert.

**Auditor findings (2026-12-22): BLOCKING 0.**
* Fixed by this feature: sign-in and open sessions ignore status (Block 1); suspend leaves the user signed in elsewhere (Block 1); self-suspend in Settings (`settings_controller.rb:47-48`) ends only the current session (Block 1, Proposal: end all of them); `resend_verification` sends nothing (Block 3); sign-up has no rate limit (Block 2).
* Added to Block 4 (Proposal), since it touches the same controller: refused-case specs for app users, content creators and Adam Admin on `system_admin/users#approve/suspend/reactivate/reject/role/show` (today only Gary is covered, some not even him).
* Deferred: Sam can suspend himself or change his own role through the controller (only the view hides it, `users_controller.rb:36-53`); `#role` with an unknown value gives a 500 (`:51`); Gary has no refused spec on `PATCH /settings` and `POST /settings/resend_verification` (Block 3 adds the second).

---

# INTEGRATION / MIGRATION
* Call sites to change:
  * [ ] `RegistrationsController#create` (`app/controllers/registrations_controller.rb:20`): send the verification email.
  * [ ] `SessionsController#create` (`app/controllers/sessions_controller.rb:9`): status check.
  * [ ] `Authentication#find_session_by_cookie` (`app/controllers/concerns/authentication.rb:34`): ignore sessions of users who aren't active.
  * [ ] `SettingsController#resend_verification` (`:52`) and `#update` (`:18`): really send.
  * [ ] `SystemAdmin::UsersController#approve` (`:16`) and `#suspend` (`:36`).
  * [ ] `app/views/system_admin/users/show.html.erb:103` and `index.html.erb`: verified state, disabled Approve.
  * [ ] `ApplicationMailer` sender; `config/environments/{development,production}.rb`.
  * [ ] `docs/user-guide/story/02_gary_signs_up.md`: the verification step and the sign-in messages; re-take its screenshots (as personas, from letter_opener only).
* Rollout: block by block; nothing is live yet, so no transition period. Block 1 alone already closes the security gap.
* Must keep working: the existing approve/reject/suspend emails, password reset, self-suspend in Settings, all current sign-in redirects (Start Page etc.). No existing spec signs in Pat or Sue, so Block 1 changes no current expectation.

---

# DEVELOPMENT BLOCKS

## Block 1: Only active users can sign in
**Done 2026-12-22 (PR #194).** Differences from the plan: on a public page the reason is shown with the signed-out page (flash.now); Action Cable got the same active check; Suspend is one transaction; rubyzip bumped to 3.9.0 in the same PR.
* Status check in `SessionsController#create` with the per-state messages; `find_session_by_cookie` ignores non-active users; `suspend` deletes the user's sessions; self-suspend in Settings ends all of the user's sessions, not only the current one (Proposal, from the audit).
* Specs: request + feature (Pat and Sue refused with their messages, wrong password unchanged, Uno allowed, Sue signed out on her next request after Sam suspends her).
* Closes S5. Fixes the security gap on its own.

## Block 2: Verification email on sign-up (first usable version)
**Done 2026-12-22 (PR #196).** Differences from the plan: the no-reply sender moved here from Block 5; the rate limit is tested by stubbing the cache store; the expired-link page says to ask a system admin until Block 3's resend page exists; User Guide Chapter 2's text updated (screenshots stay in Block 5).
* `generates_token_for`, `User#verified?`/`verify_email!`, `UserMailer#verify_email` (HTML + text), `EmailVerificationsController#show`, sending from `RegistrationsController#create`, sign-up rate limit.
* `letter_opener_web` in development plus a mailer preview, so the flow can be clicked through in `bin/dev`.
* Specs: model (token valid / expired via `travel` / after email change / tampered), mailer, request (`have_enqueued_mail`), feature (Gary signs up → `perform_enqueued_jobs` → link from `ActionMailer::Base.deliveries.last` → verified → still refused at sign-in).
* Closes S6.

## Block 3: Resend and change of email
**Done 2026-12-22 (PR #197).** Differences from the plan: a pending user who hasn't verified is told to verify first at sign-in (the verified ones keep "waiting for approval"); an email change clears the flag in the same save; the Resend page's link sits next to Forgot password? on Sign In.
* `EmailVerificationsController#new/#create` (per Q-B2), linked from the sign-in refusal message and the invalid-link page; Settings **Verify Email** sends for real; changing email in Settings sends to the new address. Rate limits.

## Block 4: System Admin approval
**Done 2026-12-23 (PR #198).** Differences from the plan: Approve also requires a pending request and Reactivate a suspended account (the audit found Reactivate could let an unverified user in); a verification with no active System Admin is logged; a theme spec now fails on any undefined stylesheet variable; Nik added Rita Root and Dan Daemon as extra System Admin personas.
* Verified/not verified on the user list and page; Approve disabled with its reason and refused on the server; `UserMailer#new_sign_up` to every active System Admin (per Q-B1). Fixes Snag #33's colour token.
* Refused-case specs for app users, content creators and Adam Admin on every `system_admin/users` action (Proposal, from the audit).

## Block 5: Production mail and go-live
**Done 2026-12-23 (PR #199).** Differences from the plan: `/config/credentials/*.key` added to `.gitignore` (a production key wasn't ignored); local CI runs the data guard too; the runbook checks the Postmark token before go-live and failed mail jobs after deploy. **The sign-up feature is complete in the repo;** the runbook and PVT are Nik's.
* `postmark-rails`, `delivery_method :postmark`, credentials key, sender `no-reply@bergstromdomain.com`, production `default_url_options`.
* A CI job that runs `.claude/hooks/data-guard.sh scan` (the pre-commit hook can be skipped with `--no-verify`; CI is the backstop).
* User Guide Chapter 2 and its screenshots.
* Runbook items for Nik (deploy-readiness): Postmark account and sender signature, DNS (SPF, DKIM, return-path CNAME, DMARC with a reporting alias), production credentials, the PVT script below.
* Closes E1, E2, and the repo side of E3.

### PVT script (Nik, on production, after Block 5 is deployed)
1. Sign up with the PVT inbox (an alias you control; write "the PVT inbox" in notes, never the address).
2. The email arrives within a few minutes, not in spam; headers show SPF and DKIM pass; the link starts with `https://bergstromdomain.com/`. Postmark's activity log shows it delivered.
3. Sign in before verifying: refused with the verify message. Use the resend option: a second email arrives.
4. Click the link: verified. Sign in: refused, waiting for approval.
5. Each System Admin gets the new-sign-up email.
6. Sam opens the user: verified shown, Approve enabled. Approve: the approved email arrives; sign in works.
7. Sam suspends: the PVT user is signed out and refused at sign-in.
8. Clean up: reactivate isn't needed; reject the PVT user (removes the account; don't report snags as that user, or reject is refused).
9. Optional: one email to mail-tester.com for a deliverability score.

---

# DEFINITION OF DONE (per block)
* Spec covers Happy / Negative / Alternative / Edge cases
* Red → Green → Refactor followed; full suite green, coverage not regressed
* RuboCop and Brakeman clean; bundler-audit clean
* Commit(s) follow `<App>: <type>: <description>` format
* All retrofitted call sites verified, old pattern fully removed (no dual implementations left behind)
* Confirmed with me before moving to the next block
* Feature-specific:
  * Block 2 onwards: clicked through in `bin/dev` with letter_opener (Nik).
  * No real email address in any committed file, mailer preview, screenshot or test result (the data guard passes, `scan` included).
  * Readiness doc items S5, S6, E1, E2 updated with their evidence; Snag #1 set to Done with Fixed In.

---

# DEFERRED / PHASE 2
* Controller guard so Sam can't suspend himself or change his own role; `#role` validation instead of a 500 (auditor).
* Notify the old address when the email is changed in Settings.
* Delete unverified pending accounts after N days (a purge job like the soft-delete ones).
* Postmark bounce/complaint webhooks (mark an address as undeliverable).
* Users asking to become Content Creators (Snag #13).
* `User#full_name` (`BergstromDomain_Feature_Sign_Up.md`).

---

# OPEN QUESTIONS

### Decided 2026-12-22 (in chat)
* Approve stays disabled until the email is verified.
* The sign-in page offers a pending user a way to resend the verification email.
* Every System Admin is told about a new sign-up.
* Pending users can reset their password; it doesn't sign them in.
* Mail: Postmark (HTTPS API), sender `no-reply@bergstromdomain.com`. Hosting: DigitalOcean likely, not decided.

### Q-B1 ⭐(Block 4) When do the System Admins get the new-sign-up email?
* **Option A:** when the user verifies their email. Admins only hear about requests they can act on (Approve is disabled before that), and fake sign-ups with someone else's address never reach them.
* **Option B:** straight after sign-up. Admins know sooner, but get emails for requests they can't approve yet, including spam.
* **Default:** Option A, since an unverified request can't be approved anyway.

A: Default taken: Option A (Nik, 2026-12-22: "All good").

### Q-B2 ⭐(Block 3) How does a pending user ask for the email again?
* **Option A:** a small public page, **Resend Verification Email**, asking for the email address, answering "if an account with that address is waiting for verification, we've sent a new link" whatever is typed. Linked from the sign-in refusal and the invalid-link page. Same pattern as Forgot Password; reveals nothing.
* **Option B:** a button in the sign-in refusal message itself, remembering the user in the session after the correct password. One click less, but a second way of identifying a user to maintain.
* **Default:** Option A, as it copies password reset and needs no session state.

A: Default taken: Option A (Nik, 2026-12-22: "All good").

### Q-B3 How long is the verification link valid?
* **Option A:** 24 hours.
* **Option B:** 7 days, fewer "expired" resends, but a leaked link works longer.
* **Default:** Option A, since resending is one step.

A: Default taken: Option A (Nik, 2026-12-22: "All good").

### Q-P1 What can Sue Suspended still do without signing in?
* **Option A:** nothing changes for her: she can still reset her password and verify an email, and is refused at sign-in either way.
* **Option B:** password reset and resend say the usual "if an account exists…" but send nothing to suspended users.
* **Default:** Option A: neither lets her in, and Option B adds a special case for no gain.

A: Default taken: Option A (Nik, 2026-12-22: "All good").

## Can wait
### Q-B4 Should unverified pending accounts be removed automatically after some days?
* **Option A:** no, Sam rejects them by hand (now).
* **Option B:** a purge job after 30 days (Deferred).
* **Default:** Option A for now, listed under Deferred.

A: Default taken: Option A (Nik, 2026-12-22: "All good").

---

# TEST DESIGN

## Block 1: Only active users can sign in

### Scope
Resources: User (status), Session. Actions: Sign In (`sessions#create`), any signed-in request (resuming a session), Suspend (`system_admin/users#suspend`), Delete Account (self-suspend, `settings#destroy`).
States: pending, active, suspended. Not applicable: Create / List / Show / Edit / Delete of a record (no new resource); email verification (Block 2 splits the pending message into "verify first" and "waiting for approval").

Messages (Proposal): pending → "Your sign up request is waiting for a system admin's approval."; suspended → "Your account is suspended."; an open session ended because the user isn't active → sign-in page with the same message for their state.

### Persona × action matrix
| Action | Gary | Pat | Sue | Uno/Ulrika | Charlie/Chris/Curtis | Adam | Sam |
|---|---|---|---|---|---|---|---|
| Sign in, right password | no account: "Try another…" | refused, pending message, no session | refused, suspended message, no session | ✔ as today | ✔ as today | ✔ | ✔ |
| Sign in, wrong password | "Try another…" | "Try another…" (no status shown) | "Try another…" (no status shown) | "Try another…" | same | same | same |
| Open session, next request | n/a | ended → sign-in, pending message | ended → sign-in, suspended message | ✔ | ✔ | ✔ | ✔ |
| Suspend (Sam suspends X) | n/a | n/a | n/a | all of X's sessions deleted | same | same | n/a (view hides it; Deferred) |
| Delete Account (self) | n/a | n/a | n/a | all own sessions deleted, signed out | same | same | same |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Signs in an active user as today | Uno | — | sign in | redirected to root, signed in (existing `sign_in_spec.rb:9` stays green) | feature · spec/features/auth/sign_in_spec.rb (existing) |
| H2 | Ends all of a user's sessions when Sam suspends them | Sam, Uno | Uno has 2 sessions | Sam clicks Suspend | `uno.sessions.count == 0`; status suspended | feature · spec/features/system_admin/user_actions_spec.rb |
| H3 | Ends all of the user's sessions on Delete Account | Uno | Uno has a 2nd session (another device) | Delete Account, confirm | `uno.sessions.count == 0`; home with notice | request · spec/requests/settings_spec.rb (new) |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Refuses Pat with the pending message | Pat | — | sign in with right password | stays on sign-in; pending message; no avatar | feature · spec/features/auth/sign_in_spec.rb |
| N2 | Refuses Sue with the suspended message | Sue | — | sign in with right password | stays on sign-in; suspended message | feature · spec/features/auth/sign_in_spec.rb |
| N3 | Creates no session and sets no cookie for Pat or Sue | Pat, Sue | — | `post session_path` | `Session.count` unchanged; no `session_id` cookie; redirect to new_session_path | request · spec/requests/sessions_spec.rb (new) |
| N4 | Gives Pat and Sue the ordinary message for a wrong password | Pat, Sue | — | wrong password | "Try another email address or password." (state not revealed) | request · spec/requests/sessions_spec.rb |
| N5 | Ends Sue's open session on her next request after she is suspended | Sue (active, then suspended) | Sue signed in | status → suspended; `get settings_path` | redirected to sign-in with suspended message; her Session row deleted | request · spec/requests/authentication_spec.rb (new) |
| N6 | Ends Pat's open session (status set back to pending) on the next request | Pat | session exists for a pending user (created directly) | `get settings_path` | redirected to sign-in, pending message; session row deleted | request · spec/requests/authentication_spec.rb |
| N7 | Shows a suspended user with an open session as signed out on a public page | Sue | session cookie, then suspended | `get root_path` | page renders signed out (Sign In in the top bar), no error | request · spec/requests/authentication_spec.rb |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Lets Pat sign in once Sam has approved her | Pat → active | Pat approved | sign in | signed in | request · spec/requests/sessions_spec.rb |
| A2 | Lets Sue sign in again once reactivated | Sue → active | reactivated | sign in | signed in | request · spec/requests/sessions_spec.rb |
| A3 | Refuses Pat after a password reset, with the pending message | Pat | reset token | reset password, then sign in with the new one | reset succeeds ("Password has been reset."); sign-in refused, pending message | request · spec/requests/sessions_spec.rb |
| A4 | Keeps the requested URL out of the refusal | Pat | visits /settings first (stored return-to) | sign in | refused; no redirect to /settings | request · spec/requests/sessions_spec.rb |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Refuses a suspended System Admin too (status beats role) | Sam (suspended) | `create(:user, :system_admin, status: :suspended)` | sign in | refused, suspended message | request · spec/requests/sessions_spec.rb |
| E2 | Signs in with the email in another case and still refuses Sue | Sue | — | sign in with upper-case email | suspended message | request · spec/requests/sessions_spec.rb |
| E3 | Suspending one user leaves other users' sessions alone | Sam, Uno, Ulrika | both signed in | Sam suspends Uno | Ulrika's session kept | feature · spec/features/system_admin/user_actions_spec.rb |
| E4 | ~~Leaves the sign-in rate limit counting refused attempts~~ | Pat | — | — | Dropped: the test environment's cache is `:null_store`, so `rate_limit` never triggers in specs; the rate limit code is unchanged | — |
| E5 | Persona factory check: Pat is pending and Sue suspended | — | — | build them | statuses as named (guards against a factory change hiding the tests) | covered by N1/N2 setup; no extra spec |

**Total: 3 Happy + 7 Negative + 4 Alternative + 4 Edge = 18 cases**; built as 17 specs (E4 dropped, E5 needs none) plus 3 request-level guards for cases that already passed before the change (Uno's session, wrong-password messages).

### White-box (Phase 2)
| ID | Test | Persona | Expected | Level · file | Branch |
|---|---|---|---|---|---|
| W1–W9 | Sends Uno to each remaining app Start Page after signing in (Chronicle filter / my published / my unpublished; Cookbook food types / languages; Occasions by day / week / month / event types) | Uno | redirect to that page | request · spec/requests/sessions_spec.rb | `Authentication#*_start_page_url` `when` branches, uncovered before |
| W10 | Lets Sue sign in and reach Settings again once reactivated | Sue | 200 on Settings | request · spec/requests/authentication_spec.rb | reviewer suggestion |
| W11 | Sends Gary to sign in on Delete Account, changing no one's status | Gary | sign-in redirect | request · spec/requests/settings_spec.rb | reviewer suggestion |

### Assumptions and open questions
- Messages as in Scope (Proposal). Wording can change in Block 2 without changing the tests' structure.
- A session found for a non-active user is deleted and its cookie cleared, not just ignored.
- Sam suspending himself stays Deferred (the view hides the button).

## Block 2: Verification email on sign-up

### Scope
Resources: User (`email_verified_at`, a signed token, no new column), the verification email, the verify page. Actions: Sign Up (`registrations#create`, now also sends the email), Verify (`GET /verify_email/:token`, public). Not applicable: List / Edit / Delete (nothing new is stored); resend and email change (Block 3); Approve gating and admin email (Block 4); Postmark (Block 5).

Proposals:
- The sender becomes `no-reply@bergstromdomain.com` now (one line in `ApplicationMailer`, planned for Block 5), so emails in letter_opener look right.
- The token is `generates_token_for :email_verification, expires_in: 24.hours { email_address }`; the link stops working once the address changes.
- The verify page is a result page (`auth-layout`, like Forgot Password), not a redirect: verified / already verified / invalid or expired (404 status). For a pending user it says a system admin will now review the request; for an active user it offers **Sign In**.
- Sign-up's notice becomes "Your sign up request has been submitted. Check your inbox to verify your email address."
- Rate limit on sign-up: 5 per hour per IP (`rate_limit`, like Passwords). Tested by stubbing the controller's cache store's `increment` (the test cache is a null store).
- Development: `letter_opener_web` (development group only), inbox at `/letter_opener`; a mailer preview in `spec/mailers/previews/` building an unsaved example.com user.

### Persona × action matrix
| Action | Gary | Pat | Sue | Uno/Ulrika | Charlie/Chris/Curtis | Adam | Sam |
|---|---|---|---|---|---|---|---|
| Sign Up (valid) | ✔ account created pending, email sent | n/a (has an account) | n/a | n/a | n/a | n/a | n/a |
| Verify, valid link | n/a (no account until he signs up) | ✔ verified; "a system admin will review" | ✔ verified; still can't sign in | ✔ verified; Sign In offered | same as Uno | same | same |
| Verify, bad / expired / old-address link | "invalid or has expired" (404) | same | same | same | same | same | same |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Sends the verification email when Gary signs up | Gary | — | valid sign-up | `have_enqueued_mail(UserMailer, :verify_email)`; notice names the inbox | request · spec/requests/registrations_spec.rb (new) |
| H2 | Writes the verification email with the link, to the new address | Pat | — | `UserMailer.verify_email(pat)` | to Pat; from no-reply@bergstromdomain.com; subject "Verify your email address"; HTML and text parts both carry `verify_email_url(token)` and "24 hours" | mailer · spec/mailers/user_mailer_spec.rb |
| H3 | Verifies Pat's email from the link | Pat | token | GET verify link | 200; `email_verified_at` set; page says a system admin will now review the request | request · spec/requests/email_verifications_spec.rb (new) |
| H4 | Gary signs up, opens the email, clicks the link and is verified but not yet signed in | Gary | — | sign up → perform jobs → visit link from `ActionMailer::Base.deliveries.last` → try Sign In | verified page; sign-in refused with the pending message | feature · spec/features/auth/sign_up_spec.rb |
| H5 | Generates a token that finds the user | Pat | — | `generate_token_for` / `find_by_token_for` | returns Pat | model · spec/models/user_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Sends no email when sign-up fails validation | Gary | blank first name | submit | no mail enqueued; form re-rendered | request · spec/requests/registrations_spec.rb |
| N2 | Sends no email when the profile image is missing | Gary | — | submit without image | no mail enqueued | request · spec/requests/registrations_spec.rb |
| N3 | Refuses a tampered link | anyone | token with a changed character | GET | 404; "invalid or has expired"; nobody verified | request · spec/requests/email_verifications_spec.rb |
| N4 | Refuses an expired link (after 24 hours) | Pat | `travel 24.hours + 1.minute` | GET | 404; Pat not verified | request · spec/requests/email_verifications_spec.rb |
| N5 | Refuses a link for an address that has since changed | Uno | token, then email changed | GET | 404; not verified | request · spec/requests/email_verifications_spec.rb |
| N6 | Doesn't find a user from an expired, tampered or old-address token | Pat | — | `find_by_token_for` | nil in each case | model · spec/models/user_spec.rb |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Verifies an active user and offers Sign In | Uno | token | GET | verified; Sign In link | request · spec/requests/email_verifications_spec.rb |
| A2 | Verifies Sue Suspended's email, without letting her in | Sue | token | GET, then sign in | verified; sign-in still refused with the suspended message | request · spec/requests/email_verifications_spec.rb |
| A3 | Works while someone else is signed in | Pat's link, Uno signed in | — | GET as Uno | Pat verified; Uno still signed in | request · spec/requests/email_verifications_spec.rb |
| A4 | Shows the verified icon in Settings once verified | Uno | token | GET, then Settings | `settings-email-verified` shown, no Verify Email button | feature · spec/features/settings/show_settings_spec.rb |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Says "already verified" on a second click and keeps the first time | Pat | verified | GET again | "already verified"; `email_verified_at` unchanged | request · spec/requests/email_verifications_spec.rb |
| E2 | Accepts the link just inside 24 hours | Pat | `travel 23.hours + 59.minutes` | GET | verified | request · spec/requests/email_verifications_spec.rb |
| E3 | Refuses the link of a user who was rejected (removed) meanwhile | Pat | token, then Pat destroyed | GET | 404 | request · spec/requests/email_verifications_spec.rb |
| E4 | Uses the email address in any case: the token still works after normalisation | Gary | sign up as `Gary.Guest@example.com` | link | verified (address stored lower case, token matches) | covered by H4 |
| E5 | `verify_email!` sets the time once and `email_verified?` reflects it | Pat | — | call twice | first time kept; predicate true | model · spec/models/user_spec.rb |
| E6 | Doesn't route `/letter_opener` outside development | — | test env | `recognize_path` | not routable | request · spec/requests/email_verifications_spec.rb |
| E7 | Renders the mailer preview without touching real users | — | — | `UserMailerPreview.new.verify_email` | to an example.com address | mailer · spec/mailers/user_mailer_spec.rb |

**Total: 5 Happy + 6 Negative + 4 Alternative + 7 Edge = 22 cases** (E4 covered by H4); plus the rate limit, tested after review (stubbed cache store). The model cases live in spec/models/user_email_verification_spec.rb, not user_spec.rb.

### White-box (Phase 2)
| ID | Test | Persona | Expected | Level · file | Branch |
|---|---|---|---|---|---|
| W1 | Writes the approval email to the approved user | Uno | to, subject, greeting | mailer · spec/mailers/user_mailer_spec.rb | `UserMailer#approved`, never rendered before (only enqueued) |
| W2 | Writes the suspension email to the suspended user | Sue | to, subject, greeting | mailer · spec/mailers/user_mailer_spec.rb | `UserMailer#suspended`, same |
| W3 | Sends the email to the address as stored, in lower case | Gary | mail enqueued for the normalised address | request · spec/requests/registrations_spec.rb | reviewer suggestion (sections) |
| W4 | Sends no email when the address is already taken | Gary | 422, no mail | request · spec/requests/registrations_spec.rb | uniqueness branch of `@user.save` |
| W5 | Gives each user a different link | Pat, Uno | links differ | mailer · spec/mailers/user_mailer_spec.rb | reviewer suggestion (sections) |

### Assumptions and open questions
- The proposals above (sender now, result page with 404 for a bad link, notice wording, rate limit numbers).
- Sign-up while signed in stays possible (as today); not part of this block.

## Block 3: Resend and change of email

### Scope
Resources: User (`email_verified_at`), the verification email. Actions: Resend (public page, `email_verifications#new/#create`), Settings **Verify Email** (`settings#resend_verification`), Settings email change (`settings#update`), Sign In's message for a pending user. Not applicable: List / Show / Delete (nothing new stored); Approve gating and the admin email (Block 4); notifying the old address (Deferred).

Proposals:
- Public page **Resend Verification Email** at `/email_verification/new` (Q-B2 Option A), styled like Forgot Password: one Email address field, **Send Verification Email** button, **Cancel** back to Sign In. Whatever is typed, it answers on the Sign In page: "If an account with that address is waiting for verification, we've sent a new link." It sends only to an existing, not yet verified address (any status, Q-P1 Option A). Rate limit 3 per 15 minutes per IP.
- Sign In gets a **Resend verification email** link under **Forgot password?**. A pending user whose email isn't verified is now told "Please verify your email address first. Use Resend verification email below if you need a new link." (Block 1 gave every pending user the "waiting for approval" message; that stays for pending users whose email is verified). The same message is used when such a user's open session ends.
- The expired-link page offers **Resend Verification Email** instead of "Ask a system admin for help".
- Settings **Verify Email** sends the email (if the address isn't verified) with the notice "Verification email sent to <address>."; if it's already verified, "Your email address is already verified." and nothing is sent. Rate limit 3 per 15 minutes.
- Settings email change: as today, `email_verified_at` is cleared; now a verification email goes to the new address, with the notice "Your details have been updated. Check your inbox to verify your new email address." Changing other fields sends nothing.
- Earlier links stay valid until they expire as long as the address hasn't changed (the token is tied to the address only).
- User Guide: Chapter 2 (resend on expiry), Chapter 3 Settings (Verify Email, changing your email).

### Persona × action matrix
| Action | Gary | Pat (not verified) | Pat (verified) | Sue | Uno/Ulrika, CCs, Adam, Sam |
|---|---|---|---|---|---|
| Resend page, own address | unknown address: same notice, nothing sent | ✔ new link sent | same notice, nothing sent | not verified: ✔ sent (Q-P1 A) | not verified: ✔ sent; verified: nothing sent |
| Sign In, right password | — | refused, "verify first" message | refused, "waiting for approval" | refused, suspended | ✔ |
| Settings › Verify Email | sign-in redirect | can't sign in | can't sign in | can't sign in | ✔ sent if not verified |
| Settings › change email | sign-in redirect | — | — | — | ✔ cleared + email to new address |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Sends Pat a new link from the Resend page | Pat (not verified) | — | POST her address | `verify_email` enqueued for Pat; redirect to Sign In with the neutral notice | request · spec/requests/email_verifications_spec.rb |
| H2 | Resends from the sign-in page and verifies with the new link | Pat | old link expired | Sign In › Resend verification email › submit › perform jobs › visit link | verified page | feature · spec/features/auth/resend_verification_spec.rb (new) |
| H3 | Sends Uno's verification email from Settings | Uno (not verified) | — | POST resend_verification | mail enqueued for Uno; notice "Verification email sent to <address>." | request · spec/requests/settings_spec.rb |
| H4 | Sends a verification email to Uno's new address when he changes it | Uno (verified) | — | PATCH settings with a new email | `email_verified_at` nil; mail enqueued with the new address; notice mentions the new email | request · spec/requests/settings_spec.rb |
| H5 | Tells Pat to verify first when she signs in unverified | Pat (not verified) | — | sign in | "Please verify your email address first…" | request · spec/requests/sessions_spec.rb (changed expectation) |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Sends nothing for an unknown address, with the same notice | Gary | — | POST unknown address | no mail; same notice | request · spec/requests/email_verifications_spec.rb |
| N2 | Sends nothing for an address that is already verified, with the same notice | Pat (verified) | — | POST | no mail; same notice | request · spec/requests/email_verifications_spec.rb |
| N3 | Sends nothing from Settings when the address is already verified | Uno (verified) | — | POST resend_verification | no mail; "already verified" notice | request · spec/requests/settings_spec.rb |
| N4 | Sends Gary to sign in from Settings › Verify Email | Gary | — | POST resend_verification | sign-in redirect; no mail | request · spec/requests/settings_spec.rb |
| N5 | Sends nothing when Uno updates only his name | Uno | — | PATCH first name | no mail; `email_verified_at` kept | request · spec/requests/settings_spec.rb |
| N6 | Sends nothing when the email change fails validation | Uno | Ulrika's address | PATCH with Ulrika's email | 422; no mail; Uno still verified | request · spec/requests/settings_spec.rb |
| N7 | Refuses a fourth resend within 15 minutes (public page) | Gary | stubbed store | POST | redirected back with "Too many requests…", nothing sent | request · spec/requests/email_verifications_spec.rb |
| N8 | Refuses a fourth Settings resend within 15 minutes | Uno | stubbed store | POST | redirected to Settings with the alert; nothing sent | request · spec/requests/settings_spec.rb |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Resends to Sue Suspended when her address isn't verified | Sue | — | POST | mail enqueued | request · spec/requests/email_verifications_spec.rb |
| A2 | Keeps the waiting-for-approval message for Pat once her email is verified | Pat (verified) | — | sign in | waiting message | request · spec/requests/sessions_spec.rb |
| A3 | Ends an unverified Pat's open session with the verify-first message | Pat | session, then pending | GET Settings | verify-first message | request · spec/requests/authentication_spec.rb (changed expectation) |
| A4 | Offers Resend Verification Email on the expired-link page | — | expired link | GET | link to the Resend page | request · spec/requests/email_verifications_spec.rb |
| A5 | Verifies the new address from the link sent on an email change | Uno | changed email, perform jobs | visit link | verified; Settings shows the verified icon | feature · spec/features/settings/edit_settings_spec.rb |
| A6 | Shows the Resend page with its field and buttons, linked from Sign In | Gary | — | Sign In › Resend verification email | page with Email address, Send Verification Email, Cancel | feature · spec/features/auth/resend_verification_spec.rb |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Matches the address in any case and with spaces | Pat | — | POST "  PAT…@EXAMPLE.COM " | mail enqueued for Pat | request · spec/requests/email_verifications_spec.rb |
| E2 | Answers a blank address with the same notice | Gary | — | POST "" | no mail; same notice | request · spec/requests/email_verifications_spec.rb |
| E3 | Keeps an earlier link working after a resend (same address) | Pat | link 1, then resend | visit link 1 | verified | request · spec/requests/email_verifications_spec.rb |
| E4 | Changing the email back to the same address (different case) sends nothing | Uno (verified) | — | PATCH with his address in capitals | no mail; still verified | request · spec/requests/settings_spec.rb |

**Total: 5 Happy + 8 Negative + 6 Alternative + 4 Edge = 23 cases.** Specs whose expectations change on purpose: the "pending" messages for an unverified Pat in sessions_spec.rb, authentication_spec.rb and sign_in_spec.rb (now "verify first").

### White-box (Phase 2)
| ID | Test | Persona | Expected | Level · file | Branch |
|---|---|---|---|---|---|
| W1–W3 | Re-renders Chronicle, Cookbook and Occasions settings for a Default Visibility that isn't a choice, saving nothing | Uno | 422, nothing saved | request · spec/requests/settings_spec.rb | `update_*_settings` else branches (enum `validate: true`) |
| W4 | Sends Uno to the Chronicle "browse posts" Start Page after signing in | Uno | redirect to Blog Posts | request · spec/requests/sessions_spec.rb | `chronicle_start_page_url` first `when`, wrongly assumed covered in Block 1 |
| W5–W6 | Still sends the third resend (public page and Settings) within 15 minutes | Pat, Uno | mail enqueued | request · email_verifications_spec.rb, settings_spec.rb | reviewer: pins the limit at 3 |

Not covered: `settings#update_preferences`'s else branch (`settings_controller.rb:78`): nothing in `preferences_params` can fail a User validation, so it looks unreachable (dead code), left as is.

### Assumptions and open questions
- The proposals above (page names, messages, rate limits, the new verify-first message).
- E4 assumes `normalizes` makes the capitalised address equal, so nothing changes.

## Block 4: System Admin approval

### Scope
Resources: User (status, `email_verified_at`), the new-sign-up email to System Admins. Actions: List and Show in User Management (verified state shown), Approve (only verified users), the notification when a pending user verifies, plus refused-case specs for every `system_admin/users` action. Fixes Snag #33. Not applicable: Create / Edit / Delete of a record (none new); Postmark (Block 5).

Proposals:
- User Management list and user page: an envelope next to the email, the same icons as Settings (`mail-check` "Email verified" / `mail-warning` "Email not verified").
- User page, pending and not verified: **Approve** is shown disabled with "Email not verified yet" written beside it (not only a tooltip); **Reject** still works.
- `approve` refuses an unverified user on the server too: back to their page with the alert "<Name>'s email address isn't verified yet, so the request can't be approved." and nothing changes, no email.
- The email: `UserMailer#new_sign_up(admin:, user:)`, one per active System Admin (`User.system_admin.active`), subject "A sign-up is waiting for approval", with the name, the email address, the Message to Admin and a link to the user's page in User Management. Sent when a **pending** user verifies for the first time (Q-B1 Option A); not on a second click, not for active or suspended users.
- Snag #33: `.email-unverified` uses `--color-warning` (defined in both themes) instead of the undefined `--color-error`; a theme spec fails if a stylesheet uses a variable no one defines (the carousel's `--ring-angle` / `--ring-radius`, set by JavaScript, are allowed).
- User Guide "Sam manages users": the envelope, the disabled Approve, the email; the "site doesn't send emails yet" note goes.

### Persona × action matrix
| Action | Gary | Pat/Sue (can't sign in) | Uno/Ulrika | Charlie/Chris/Curtis | Adam | Sam |
|---|---|---|---|---|---|---|
| User Management list / user page | sign-in redirect | sign-in redirect | refused → home, "not authorised" | same | same | ✔ with the envelope |
| Approve, verified pending user | sign-in redirect | — | refused | refused | refused | ✔ |
| Approve, unverified pending user | sign-in redirect | — | refused | refused | refused | ✘ disabled button; server refuses with the alert |
| Reject / Suspend / Reactivate / Change Role | sign-in redirect | — | refused | refused | refused | ✔ (as today) |
| New-sign-up email | — | — | — | — | — | ✔ received (every active System Admin) |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Approves a pending user whose email is verified | Sam | Pat verified | Approve | active; approved email; notice | feature · spec/features/system_admin/user_actions_spec.rb (existing example gets a verified Pat) |
| H2 | Emails Sam when Pat verifies her email | Sam, Pat | — | GET Pat's verify link | `new_sign_up` enqueued for Sam about Pat | request · spec/requests/email_verifications_spec.rb |
| H3 | Writes the new-sign-up email with the name, address, message and a link to the user's page | Sam, Pat | Pat with a Message to Admin | `UserMailer.new_sign_up` | to Sam; subject; both parts carry the name, address, message and `system_admin_user_url(pat)` | mailer · spec/mailers/user_mailer_spec.rb |
| H4 | Shows the verified envelope on the list and the user page | Sam | Pat verified, Uno not | visit list and Pat's page | `user-email-verified-<id>` for Pat, `user-email-unverified-<id>` for Uno | feature · spec/features/system_admin/user_list_spec.rb, user_detail_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Shows Approve disabled, with the reason, for an unverified pending user | Sam | Pat not verified | visit Pat's page | Approve button disabled; "Email not verified yet" visible; Reject enabled | feature · spec/features/system_admin/user_detail_spec.rb |
| N2 | Refuses to approve an unverified user on the server | Sam | Pat not verified | POST approve | redirected to Pat's page with the alert; still pending; no approved email | request · spec/requests/system_admin/users_spec.rb |
| N3 | Refuses every User Management action to Uno, Charlie and Adam | Uno, Charlie, Adam | Pat pending verified, Ulrika active, Sue suspended | index, show, approve, reject, suspend, reactivate, role | redirected home with "not authorised"; no status, role or record change | request · spec/requests/system_admin/users_spec.rb (one example per persona × action) |
| N4 | Refuses every User Management action to Gary | Gary | same | same | sign-in redirect; nothing changes | request · spec/requests/system_admin/users_spec.rb |
| N5 | Doesn't email anyone when Pat clicks her link a second time | Sam, Pat | Pat already verified | GET link again | no `new_sign_up` | request · spec/requests/email_verifications_spec.rb |
| N6 | Doesn't email System Admins when an active or suspended user verifies | Sam, Uno, Sue | — | GET their links | no `new_sign_up` | request · spec/requests/email_verifications_spec.rb |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Emails every active System Admin, one email each | Sam + a second System Admin | — | Pat verifies | two `new_sign_up` emails, one per admin | request · spec/requests/email_verifications_spec.rb |
| A2 | Leaves out a suspended System Admin | Sam + a suspended System Admin | — | Pat verifies | one email, to Sam | request · spec/requests/email_verifications_spec.rb |
| A3 | Enables Approve once Pat verifies | Sam | Pat verifies while Sam looks | reload Pat's page | Approve enabled | feature · spec/features/system_admin/user_detail_spec.rb |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Verifies Pat without error when there is no active System Admin | Pat | no System Admin | GET link | verified; no email | request · spec/requests/email_verifications_spec.rb |
| E2 | Writes the new-sign-up email when Pat left no message | Sam, Pat | no Message to Admin | `new_sign_up` | no empty "Message" line | mailer · spec/mailers/user_mailer_spec.rb |
| E3 | Uses no stylesheet variable that nothing defines (Snag #33) | — | — | scan application.css | every `var(--x)` defined, apart from the carousel's two runtime variables | spec/assets/theme_tokens_spec.rb |
| E4 | Gives the not-verified envelope a defined colour | — | — | read `.email-unverified` | uses `--color-warning` | covered by E3 |

**Total: 4 Happy + 6 Negative + 3 Alternative + 4 Edge = 17 cases** (N3/N4 expand to one example per persona × action; E4 covered by E3). Specs whose setup changes on purpose: the existing Approve examples in user_actions_spec.rb need a verified pending user.

### Assumptions and open questions
- The proposals above (icons, disabled button with visible reason, the alert, the email's contents, `--color-warning`).
- The new-sign-up email goes with `deliver_later` from the verify page, like the verification email.

## Block 5: Production mail and go-live

### Scope
Production mail delivery (Postmark), production link host, the data guard in CI, the User Guide screenshots, the go-live records. No new page, controller action or permission. Not applicable: Create / List / Show / Edit / Delete; the persona matrix (no access changes). Claude never runs anything on production or in Postmark: what Nik does is in the runbook below.

Proposals:
- `postmark-rails` in the default Gemfile group; `config/environments/production.rb`: `delivery_method = :postmark`, `postmark_settings = { api_token: Rails.application.credentials.dig(:postmark, :api_token) }`, `raise_delivery_errors = true` (a failed send fails its job instead of vanishing), `default_url_options = { host: "bergstromdomain.com", protocol: "https" }`. The template's commented-out SMTP block goes.
- Development and test keep letter_opener_web and `:test`.
- `.gitignore` gets `/config/credentials/*.key`: today a production key at `config/credentials/production.key` would not be ignored (only `/config/*.key` is), and the repo is public.
- A `data_guard` job in `.github/workflows/ci.yml` running `.claude/hooks/data-guard.sh scan` on every PR and push to main (the pre-commit hook can be skipped with `--no-verify`).
- User Guide: re-take Chapter 2's sign-up notice and Sam's three User Management screenshots (GUIDE_SCREENSHOTS=1), and add one of the verify page to Chapter 2's new step.
- Readiness doc: the "Sign-up (pending since 2026-11-07)" gap becomes done, pointing at the sign-up PRs; S5, S6, E1, E2 are covered by the repo, with E3's DNS part and the credential left to Nik.

### Happy Path
| ID | Test | Expected | Level · file |
|---|---|---|---|
| H1 | Production sends mail through Postmark with the token from credentials | `delivery_method = :postmark`, `api_token` read with `credentials.dig(:postmark, :api_token)`, no token written in the file | config · spec/config/production_mail_spec.rb (new; reads the file, as production can't boot in specs) |
| H2 | Production links point at the real domain over HTTPS | `default_url_options` host bergstromdomain.com, protocol https | config · same file |
| H3 | A failed send raises in production | `raise_delivery_errors = true` | config · same file |
| H4 | CI runs the data guard over the whole repo | ci.yml has a job running `data-guard.sh scan` | config · spec/config/ci_workflow_spec.rb (new; parses ci.yml) |

### Negative Path
| ID | Test | Expected | Level · file |
|---|---|---|---|
| N1 | No SMTP settings or example.com host left in production | neither `smtp_settings` nor `example.com` appears outside comments | config · spec/config/production_mail_spec.rb |
| N3 | A production credentials key can't be committed | `git check-ignore config/credentials/production.key` matches | config · spec/config/production_mail_spec.rb |
| N2 | Development and test don't deliver through Postmark | development is `:letter_opener_web`, test is `:test` | config · spec/config/production_mail_spec.rb |

### Alternative Paths
| ID | Test | Expected | Level · file |
|---|---|---|---|
| A1 | The postmark gem is in the bundle production builds with | `postmark-rails` is in no development/test group | config · spec/config/production_mail_spec.rb |

### Edge Cases
| ID | Test | Expected | Level · file |
|---|---|---|---|
| E1 | The data guard finds nothing in the repo today | `data-guard.sh scan` exits 0 | run once locally and in CI (CI's job is the check) |
| E2 | The screenshots show the new state | Gary's notice mentions the inbox; Sam's pages show the envelope; the verify page image exists | looked at by hand after GUIDE_SCREENSHOTS=1 |

**Total: 4 Happy + 3 Negative + 1 Alternative + 2 Edge = 10 cases** (8 as specs; E1 and E2 checked by running and looking).

### Assumptions and open questions
- The proposals above; reading the config files is the only way to check production settings without booting production.

### Runbook for Nik (Claude doesn't run these)
1. **Postmark:** create the account and a server ("bergstromdomain"), use its default Transactional message stream, and add the domain `bergstromdomain.com` (or at least the sender signature for no-reply@bergstromdomain.com).
2. **DNS** at the domain's DNS host, using the values Postmark shows: the DKIM TXT record, the Return-Path CNAME, SPF (add Postmark to the existing SPF record if there is one; a domain can have only one), and a DMARC record such as `v=DMARC1; p=none; rua=mailto:<a mailbox or alias you read>` to start. Wait until Postmark shows them verified.
3. **Production credentials** (go-live item S11): `bin/rails credentials:edit --environment production`, add `postmark: { api_token: <the server's API token> }`. The production key stays out of the repo (`config/credentials/*.key` is git-ignored from this block on) and reaches the container through the deploy tool's secrets file, as `RAILS_MASTER_KEY` does today.
4. **Postmark approval:** a new account can only send to addresses on its own domain until Postmark approves it; request approval before the PVT.
5. **Step 3 comes before the first deploy with this code.** Since Snag #133, production refuses to start without the token (`lib/required_credentials.rb`): the container stops with "Production won't start without postmark.api_token in the production credentials". Only the asset build, which runs with `SECRET_KEY_BASE_DUMMY=1`, is let through. A local `docker run` boot check of the image needs the token in its credentials too.
6. **After deploy:** run the PVT script in this Block 5 section; check Postmark's Activity for each email; check for failed mail jobs: in the production Rails console, `SolidQueue::FailedExecution.count` should be 0 (there is no job dashboard yet), and the production log for `Postmark::` errors. A temporary Postmark error isn't retried, so a failed email needs a resend (the Resend page, or Approve/Reject again).
