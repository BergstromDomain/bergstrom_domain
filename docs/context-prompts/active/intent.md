# Intent: Core Snags group 8 (sign-in, sign-up and System Admin self-actions)

* **Updated:** 2026-12-26
* **Plan doc:** `docs/context-prompts/archive/BergstromDomain_Change_Sign_In_Group_8.md` (round 2 of `BergstromDomain_Core_Snags_Plan.md`)
* **Branch:** `feature/main-core-snags-sign-in` (merged PR #221, 2026-12-26)

## Goal
The server refuses what the pages already hide, and the session and password routes list only real actions (Snags #119, #125, #126, #128, #132).

## Why now
* Next group in Nik's round 2 order. A System Admin can lock out the last System Admin or delete an active account with one POST.

## In scope
* `resource :session` and `resources :passwords` limited to their actions.
* Signed-in users redirected home from Sign Up ("You're already signed in.").
* SystemAdmin::UsersController: no self-suspend, no own role change (panel hidden on your own page), Reject only for pending users, an unknown role gets a message.
* Specs: Suspend rollback, sign-in and password-reset rate limits, DELETE /session as Gary.
* User Guide: Sam's page, own role.

## Out of scope
* A signed-in user on Sign In (stays as today, Q-B3).
* Settings self-suspend; group 9's spec gaps.

## Done when
* The TEST DESIGN cases in the plan doc pass; local CI green; Snags #119, #125, #126, #128, #132 closed after the merge.

## Constraints
* **Permissions:** the plan doc's PERMISSIONS table: nobody gains; Rita can still act on Sam.
* **Data:** no migration.
* **Privacy:** none.
