# Intent: Sign-up, Block 1 (only active users can sign in)

* **Updated:** 2026-12-22
* **Plan doc:** `docs/context-prompts/active/BergstromDomain_Feature_Sign_Up_Verification.md`
* **Branch:** `feature/sign-up-active-only`. Blocks 2-5 (verification email, resend, admin approval, Postmark) follow, one PR each.

## Goal
Pending and suspended users can't sign in or keep using an open session; suspending a user ends all their sessions.

## Why now
* Snag #1: must be done before publishing. Go-live item S5; today Pat and Sue reach everything Uno reaches.

## In scope
* Status check in `SessionsController#create` with a message per state (only after the right password).
* `find_session_by_cookie` ignores sessions of users who aren't active.
* `SystemAdmin::UsersController#suspend` and self-suspend in Settings end all the user's sessions.

## Out of scope
* The verification email, resend, Approve gating, admin notification, Postmark (Blocks 2-5).
* Sam suspending himself via the controller, `#role` 500 (Deferred).

## Done when
* Pat refused with the pending message, Sue with the suspended message, wrong password unchanged, Uno and the rest sign in as today.
* Sue signed out on her next request after Sam suspends her; self-suspend ends her other sessions.
* All CI green.

## Constraints
* **Permissions:** PERMISSIONS matrix rows sessions#create and "any signed-in page" in the plan doc.
* **Data:** no migration.
* **Privacy:** persona addresses (example.com) only.
