# Intent: Sign-up, Block 3 (resend and change of email)

* **Updated:** 2026-12-22
* **Plan doc:** `docs/context-prompts/active/BergstromDomain_Feature_Sign_Up_Verification.md`
* **Branch:** `feature/sign-up-resend-verification`. Blocks 1-2 merged (PRs #194, #196); Blocks 4-5 (admin approval, Postmark) follow.

## Goal
A user can get a new verification email (from a public page or Settings), and a changed email address gets verified.

## Why now
* Without it an expired link is a dead end (sign-up again fails: the address is taken), and the Settings button is a stub.

## In scope
* Public Resend Verification Email page (neutral answer, rate-limited), linked from Sign In and the expired-link page; the verify-first sign-in message for unverified pending users; Settings Verify Email really sends; an email change sends to the new address; User Guide Chapters 2-3.

## Out of scope
* Approve gating and the System Admin email (Block 4), Postmark (Block 5), notifying the old address (Deferred).

## Done when
* The Block 3 cases in TEST DESIGN pass; all CI green; Nik clicks through resend and an email change in `bin/dev` with letter_opener.

## Constraints
* **Permissions:** the Resend page is public and never says whether an account exists; Settings actions need sign-in.
* **Data:** no migration.
* **Privacy:** example.com addresses only.
