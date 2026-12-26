# CHANGE

* Title: Core Snags group 8: sign-in, sign-up and System Admin self-actions
* App: Main
* Source: Review: persona-permission-auditor and pr-test-analyzer, PRs #194, #196-#198 (Snags #119, #125, #126, #128, #132), plus the auditor's 2026-12-26 run for this plan
* Changes: `docs/context-prompts/active/BergstromDomain_Feature_Sign_Up_Verification.md` Blocks 1-4 (PRs #194, #196-#198)
* Size: Medium: one PR, branch `feature/main-core-snags-sign-in`
* Status: Done
* Done in: PR #221

**Done 2026-12-26 (PR #221).** Differences from the plan: the route checks use `recognize_path` in the request specs, not spec/routing; the sign-up check runs before the rate limit (E5, added in review).

A blank `A:` under a question means "take the default".

---

## Today
* **#119** `config/routes.rb:6` `resource :session` routes show, edit and update. `SessionsController` has none of them (`app/controllers/sessions_controller.rb`), so all three give a 404, Gary's included. **The same pattern:** `config/routes.rb:11` `resources :passwords` routes index, show and destroy, which `PasswordsController` doesn't have either (see Q-B2).
* **#128** `app/controllers/registrations_controller.rb:3` `allow_unauthenticated_access` covers every action and nothing checks `authenticated?`. A signed-in user (Uno to Sam) gets the Sign Up form and can submit it. That creates a second, pending account and sends its verification email (:11-21). The home page hides its Sign Up band from signed-in users (`app/views/pages/home.html.erb:81`), but `/sign_up` still works.
* **#132** `app/controllers/system_admin/users_controller.rb`:
  - `suspend` (:45-53) has no self check. Only the view hides the button on Sam's own page (`app/views/system_admin/users/show.html.erb:130`). A POST suspends Sam and ends all his sessions. If he is the only System Admin, nobody is left to reactivate him.
  - `role` (:66-70) has no self check and no "last System Admin" check. The Change Role panel shows on Sam's own page (`show.html.erb:63-91`). The User Guide says so: "nothing stops you changing it" (`docs/user-guide/system_admin/01_sam_manages_users.md:63`).
  - `role` with an unknown or blank value fails the enum's `validate: true` (`app/models/concerns/roleable.rb:11`). `update!` then raises, and Sam gets Rails' 422 error page with no message.
  - **Found by the auditor, not in a snag:** `reject` (:34-43) has no `pending?` check. The button shows only for pending users (`show.html.erb:103`), but a POST permanently deletes any user without snags: active or suspended users, Rita or Dan, or Sam himself.
* **#125** `users_controller.rb:47-50`: nothing tests that the Suspend transaction rolls the status back when ending the sessions fails.
* **#126** `sessions_controller.rb:4` and `passwords_controller.rb:5` each have a rate limit (10 per 3 minutes, "Try again later."), and neither is tested. The sign-up limit is (`spec/requests/registrations_spec.rb:54`, stubbing `cache_store.increment`).

## Wanted
* Routes only for actions that exist: a request for a missing one is a plain routing 404, and the route list is honest.
* A signed-in user can't open or submit Sign Up (see Q-B1).
* The server, not only the page, refuses what the page already hides:
  - Sam suspending himself;
  - Sam changing his own role (see Q-P1);
  - rejecting anyone who isn't a pending sign-up request.
* An unknown role gets a message, not an error page.
* Tests for the Suspend rollback and the two rate limits.

## Why
* A System Admin can lock the site out of its last System Admin with one POST, or delete an active account that the page never offers to reject.
* A signed-in user making a second account by accident gets a confusing email and leaves an orphan pending request in Sam's queue.

## Review findings
* LISTED config/routes.rb:3 (as of fd908d7): `resource :session` routes edit, show and update, which have no action (404). Fix: `only: %i[new create destroy]`. (persona-permission-auditor) → Snag #119
* LISTED registrations_controller.rb (as of 3698023): a signed-in user can still submit Sign Up and create another pending account. (persona-permission-auditor) → Snag #128
* LISTED users_controller.rb (as of 6925fb5): Sam can still suspend himself or change his own role through the controller, and an unknown `role` value errors. (persona-permission-auditor) → Snag #132
* [2] users_controller.rb:38-41 (as of fd908d7): nothing tests the Suspend rollback. Fix: a fault-injection request spec. (pr-test-analyzer) → Snag #125
* [6] spec/requests/sessions_spec.rb (as of 3698023): the sign-in and password-reset rate limits are untested. (pr-test-analyzer) → Snag #126
* All of them were left for later because they sat outside the block being built.

## What it touches
* **Code:**
  - `config/routes.rb`: `resource :session, only: %i[new create destroy]`, and `resources :passwords` limited the same way per Q-B2;
  - `RegistrationsController`: a before_action for signed-in users, per Q-B1;
  - `SystemAdmin::UsersController`: `suspend`, `role` and `reject` guards;
  - `app/views/system_admin/users/show.html.erb`: the Change Role panel on Sam's own page, per Q-P1.
* **Permissions:** yes, see the table below. No persona gains anything. Signed-in users lose Sign Up. Sam loses suspend, role and reject on himself, and reject on anyone who isn't pending.
* **Specs that change on purpose:** none expect the behaviour being removed. `spec/features/auth/sign_in_spec.rb:189` (a signed-in Uno sees the Sign In page) stays, see Q-B3.
* **New specs:**
  - `spec/requests/sessions_spec.rb`: missing routes, rate limit, DELETE as Gary;
  - `spec/requests/passwords_spec.rb` or the existing password specs: missing routes, rate limit;
  - `spec/requests/registrations_spec.rb`: signed-in personas;
  - `spec/requests/system_admin/users_spec.rb`: self, last admin, unknown role, reject on non-pending, Rita acting on Sam, the rollback;
  - `spec/features/system_admin/user_detail_spec.rb`: the role panel on Sam's own page.
* **User Guide:** `docs/user-guide/system_admin/01_sam_manages_users.md:63` (own role) changes per Q-P1. :67 already says "You can't suspend yourself", and the server will now enforce it. :40 (Reject is for requests) stays. Nik loads it with `bin/rails guide_pages:load[system_admin]`.
* **Data:** none. No migration.

## Proposals (agreed with the defaults, 2026-12-26)
* **Proposal:** Suspend on yourself → redirect to your own page with "You can't suspend yourself here. To suspend your own account, use Settings." Self-suspend in Settings (`app/controllers/settings_controller.rb:53`) stays as it is.
* **Proposal:** Reject on a user who isn't pending → "Only a pending sign-up request can be rejected." This matches Approve's wording (`users_controller.rb:20`), and it also covers Sam rejecting himself, since he is active.
* **Proposal:** an unknown or blank role → redirect to the user's page with "Choose one of the roles in the list." and nothing changed (`update`, not `update!`).
* **Proposal:** an extra spec: DELETE `/session` as Gary is sent to sign in (the auditor found no request spec).

## PERMISSIONS
✔ allowed, ✘ refused. Pat and Sue have no session (sign-in refuses them and ends an open one, `app/controllers/concerns/authentication.rb:37-46`), so they get what Gary gets.

| Action (controller#action) | Gary | Pat | Sue | Uno | Ulrika | Charlie (owner) | Chris | Curtis | Adam | Sam | Guard | Today |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| registrations#new, #create (GET/POST `/sign_up`) | ✔ | ✔ | ✔ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | new: signed-in → redirect (Q-B1) | public, all ✔ |
| sessions#show, #edit, #update | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | no route (routing 404) | route exists, no action: 404 for all |
| passwords#index, #show, #destroy | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | no route, per Q-B2 | route exists, no action: 404 for all |
| system_admin/users#suspend on **himself** | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | require_system_admin! + new self check | Sam ✔ (button hidden only) |
| system_admin/users#role on **himself** | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | require_system_admin! + new self check (Q-P1 Option A) | Sam ✔, also as the last System Admin |
| system_admin/users#reject a **non-pending** user | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | require_system_admin! + new pending? check | Sam ✔ on anyone without snags |
| system_admin/users#suspend, #role on **another** user | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✘ | ✔ | require_system_admin! (unchanged) | same |

* Rita and Dan follow Sam's column. Rita may still change Sam's role and suspend him (one System Admin acting on another), and a spec will show it.
* sessions#new and #create for a signed-in user: unchanged, see Q-B3.

## Test cases
test-case-design Phase 1 writes them after the gate. Outline:
* **Happy:** Gary signs up (unchanged); Sam suspends Alex, changes Alex's role, rejects Pat (unchanged); Rita changes Sam's role.
* **Negative:**
  - Uno, Charlie, Adam and Sam on GET and POST `/sign_up`: redirected, and no user is created and no email sent;
  - Sam suspends himself, changes his own role, rejects himself, rejects Uno (active) and Sue (suspended): refused, and nothing changes;
  - an unknown or blank role;
  - GET `/session`, GET `/session/edit` and PATCH `/session`, plus the passwords index, show and destroy: 404;
  - DELETE `/session` as Gary.
* **Alternative:** Rita on Sam; Pat on Sign Up (treated as signed out).
* **Edge:**
  - the 11th sign-in and the 11th reset request in 3 minutes give "Try again later." (stub `cache_store.increment`);
  - Suspend when ending the sessions raises: the user is still active and no email is sent (#125);
  - Sam's own page shows no Change Role panel (per Q-P1).

## Deferred
* A signed-in user on Sign In (sessions#new/#create): see Q-B3.
* One System Admin demoting or suspending the last *other* System Admin (Rita on Sam when Sam is the only other one): Option A of Q-P1 still always leaves the acting admin, so the site keeps a System Admin.

# OPEN QUESTIONS

### ⭐ Q-B1: A signed-in user opens or submits Sign Up (#128)
* **Option A:** redirect to the home page with "You're already signed in." Nothing is created.
* **Option B:** redirect to Settings, where they manage their own account.
* **Option C:** show the Sign Up page with a note and no form.
* **Default:** Option A. It's the simplest, and signed-in users never see a Sign Up link anyway.

A: Default taken: Option A (Nik, 2026-12-26: "Yes to all defaults").

### ⭐ Q-P1: Sam changes his own role (#132)
* **Option A:** refuse any change to your own role, with "You can't change your own role. Another System Admin can." Hide the Change Role panel on your own page, as the Suspend button already is. This can never leave the site without a System Admin.
* **Option B:** allow it, except demoting the last System Admin ("You're the only System Admin, so you can't change your role.").
* **Option C:** allow it, as today, and only fix the unknown-role error.
* **Default:** Option A. It matches Suspend, and the guide's "be careful with your own role" warning becomes a rule.

A: Default taken: Option A (Nik, 2026-12-26: "Yes to all defaults").

### Q-B2: Also limit `resources :passwords` to the actions it has (new, create, edit, update)?
Index, show and destroy are routed but missing, the same pattern as #119.
* **Option A:** yes, in this PR.
* **Option B:** no, report it as its own snag.
* **Default:** Option A. It's one line next to the #119 fix.

A: Default taken: Option A (Nik, 2026-12-26: "Yes to all defaults").

## Can wait

### Q-B3: A signed-in user opens Sign In
Today they get the form (`spec/features/auth/sign_in_spec.rb:189`), and submitting it makes a second session.
* **Option A:** leave it, as today.
* **Option B:** redirect them like Sign Up (Q-B1), changing that spec on purpose.
* **Default:** Option A. No snag asks for it, and signing in again as someone else is harmless.

A: Default taken: Option A (Nik, 2026-12-26: "Yes to all defaults").

# TEST DESIGN

## Group 8: sign-in, sign-up and System Admin self-actions

### Scope
Resources: Session, password reset, sign-up (User), User Management. Actions: sign up (new, create), sign out, suspend, change role, reject; the rate limits on sign-in and reset requests. No new pages, so there is no List, Show or Edit to design beyond the routes being removed. Approve and Reactivate on yourself are already refused by their status checks (not pending, not suspended) and don't change.

### Persona × action matrix
| Action | Gary / Pat / Sue | Uno, Charlie, Adam | Sam on himself | Sam on another user | Rita on Sam |
|---|---|---|---|---|---|
| Sign Up (GET/POST) | ✔ form, account created | home, "You're already signed in.", nothing created | home, same | — | — |
| /session show, edit, update | not routable | not routable | not routable | — | — |
| /passwords index, show, destroy | not routable | not routable | not routable | — | — |
| Suspend | sign in (unchanged) | root, "not authorised" (unchanged) | refused, "use Settings" | ✔ (unchanged) | ✔ |
| Change Role | sign in (unchanged) | root, "not authorised" (unchanged) | refused; no panel on his page | ✔; unknown role refused | ✔ |
| Reject | sign in (unchanged) | root, "not authorised" (unchanged) | refused (not pending) | pending ✔; active or suspended refused | — |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Lets Rita Root change Sam's role: one System Admin can still act on another | Rita | Sam | PATCH role, admin | Sam is admin; "Role updated." | request · spec/requests/system_admin/users_spec.rb |
| H2 | Lets Rita Root suspend Sam | Rita | Sam signed in elsewhere | POST suspend | Sam suspended, his sessions gone, the email enqueued | request · users_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Sends a signed-in user home from Sign Up | Uno, Charlie, Adam, Sam (each) | signed in | GET /sign_up | root; "You're already signed in." | request · spec/requests/registrations_spec.rb |
| N2 | Creates no second account when a signed-in user submits Sign Up | Uno, Sam | signed in | POST /sign_up with a new address and image | root; same notice; User.count unchanged; no verify_email mail; Uno still signed in | request · registrations_spec.rb |
| N3 | Doesn't route GET /session, GET /session/edit or PATCH/PUT /session | — | — | routing | not routable; new, create and destroy still are | request (recognize_path) · spec/requests/sessions_spec.rb |
| N4 | Doesn't route the password reset's index, show or destroy | — | — | routing | not routable; new, create, edit and update still are | request (recognize_path) · spec/requests/passwords_spec.rb (new) |
| N5 | Refuses Sam suspending himself, keeping him active and signed in | Sam | signed in | POST suspend on Sam | his page; "You can't suspend yourself here. To suspend your own account, use Settings."; still active; session kept; no email | request · users_spec.rb |
| N6 | Refuses Sam changing his own role, even to another value | Sam | Rita also exists | PATCH role on Sam, admin | his page; "You can't change your own role. Another System Admin can."; still system_admin | request · users_spec.rb |
| N7 | Refuses the last System Admin changing his own role | Sam (only one) | — | PATCH role on Sam, app_user | same refusal; still system_admin | request · users_spec.rb |
| N8 | Refuses rejecting an active user, who stays with no email sent | Sam | Uno | POST reject on Uno | Uno's page; "Only a pending sign-up request can be rejected."; Uno exists; no rejected mail | request · users_spec.rb |
| N9 | Refuses rejecting a suspended user | Sam | Sue | POST reject on Sue | same message; Sue exists | request · users_spec.rb |
| N10 | Refuses Sam rejecting himself | Sam | — | POST reject on Sam | same message; Sam exists and is still signed in | request · users_spec.rb |
| N11 | Refuses an unknown role with a message and changes nothing | Sam | Ulrika | PATCH role "overlord", and "" | Ulrika's page; "Choose one of the roles in the list."; still app_user | request · users_spec.rb |
| N12 | Sends Gary to sign in on DELETE /session | Gary | — | DELETE /session | redirect to sign in | request · spec/requests/sessions_spec.rb |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Shows Pat Sign Up when her old session was ended: she counts as signed out | Pat | a session row for Pat | GET /sign_up with her cookie | 200, the form | request · registrations_spec.rb |
| A2 | Hides Change Role on Sam's own page but shows it on Ulrika's | Sam | Ulrika | visit both pages | no user-role-panel on his; panel on hers | feature · spec/features/system_admin/user_detail_spec.rb |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Refuses an 11th sign-in within 3 minutes with "Try again later.", creating no session | Uno | stub SessionsController.cache_store.increment → 11 | POST /session, right password | new session path; "Try again later."; no Session | request · sessions_spec.rb |
| E2 | Refuses an 11th reset request within 3 minutes, sending no email | Uno | stub PasswordsController.cache_store.increment → 11 | POST /passwords | new password path; "Try again later."; no reset mail | request · spec/requests/passwords_spec.rb (new) |
| E3 | Keeps a user active, with their sessions and no email, when ending the sessions fails during Suspend | Sam | Ulrika signed in; ending her sessions raises | POST suspend | error raised (or 500); Ulrika still active; session kept; no suspended mail | request · users_spec.rb |
| E4 | Lets the 10th sign-in through: the limit isn't one too low | Uno | increment → 10 | POST /session | signed in | request · sessions_spec.rb |

Total 21: Happy 2, Negative 12, Alternative 2, Edge 5 (N1 and N2 run for 4 personas each). E5, added in review: a signed-in user over the sign-up limit is still told they're signed in (the check runs before the rate limit).

### Assumptions
- E3: `sessions.destroy_all` is made to raise with `allow_any_instance_of` on the association's relation or a stub on `User#sessions`; the request spec expects the exception (show_exceptions :rescuable lets it through as a 500 page; the assertion is the state, not the page).
- N3/N4 check the routes with `Rails.application.routes.recognize_path` inside the request specs (no spec/routing folder exists, and the test dashboard maps none) because today's missing actions already give 404 in a request spec, so only a check of the routes goes red first.
- The rate-limit stubs follow `spec/requests/registrations_spec.rb:56`.
