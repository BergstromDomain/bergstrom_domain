# Intent: Sign-up, Block 2 (verification email)

* **Updated:** 2026-12-22
* **Plan doc:** `docs/context-prompts/active/BergstromDomain_Feature_Sign_Up_Verification.md`
* **Branch:** `feature/sign-up-verification-email`. Block 1 merged (PR #194); Blocks 3-5 (resend, admin approval, Postmark) follow.

## Goal
A new user gets a verification email on sign-up and verifies their address by clicking its link.

## Why now
* Snag #1 and go-live item S6: the Sign Up page promises verification and nothing is sent.

## In scope
* `generates_token_for :email_verification` (24 h, tied to the address), `UserMailer#verify_email`, the public verify page, sending from `RegistrationsController#create`, a sign-up rate limit, sender no-reply@bergstromdomain.com, `letter_opener_web` in development, a mailer preview.

## Out of scope
* Resend and email change (Block 3), Approve gating and the System Admin email (Block 4), Postmark and production settings (Block 5).

## Done when
* The Block 2 cases in TEST DESIGN pass; all CI green; Nik clicks through sign-up → letter_opener → link in `bin/dev`.

## Constraints
* **Permissions:** the verify page is public and works only with a valid token (PERMISSIONS matrix in the plan doc).
* **Data:** no migration (`email_verified_at` exists).
* **Privacy:** example.com addresses only, in specs, previews and screenshots.
