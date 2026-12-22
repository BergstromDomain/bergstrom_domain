# Intent: Sign-up, Block 4 (System Admin approval)

* **Updated:** 2026-12-22
* **Plan doc:** `docs/context-prompts/active/BergstromDomain_Feature_Sign_Up_Verification.md`
* **Branch:** `feature/sign-up-admin-approval`. Blocks 1-3 merged (PRs #194, #196, #197); Block 5 (Postmark, go-live) follows.

## Goal
System Admins only approve users who have verified their email, can see who has, and are emailed when a sign-up is waiting.

## Why now
* Nik's decision (2026-12-22): Approve disabled until verified; every System Admin told when someone verifies.

## In scope
* The envelope in User Management (list and page), disabled Approve with its reason, the server refusal, `UserMailer#new_sign_up` to every active System Admin, refused-case specs for all `system_admin/users` actions, Snag #33 and a guard spec for undefined CSS variables, User Guide "Sam manages users".

## Out of scope
* Postmark and production mail settings (Block 5); Sam suspending himself or changing his own role through the controller (Deferred).

## Done when
* The Block 4 cases in TEST DESIGN pass; all CI green; Nik checks User Management and the email in letter_opener.

## Constraints
* **Permissions:** User Management stays System Admin only (`require_system_admin!`); the refused specs prove it per persona.
* **Data:** no migration.
* **Privacy:** example.com addresses only; the email shows the user's own Message to Admin to System Admins only.
