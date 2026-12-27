# DEFECT

* Title: A blank new password "succeeds" on Reset Password and Change Password without changing it
* App: Main
* Source: Manual testing (found by Claude switching on the pending blank-password spec, Core Snags group 13, Snag #153)
* Found in: main at 5496d4c, development and CI (rack_test and request specs)
* Severity: Minor (proposal): the browser's `required` stops a blank field, so it takes a request that skips it; but the reset also ends every session
* Status: Open
* Fixed in:

File it as `active/<Brand>_Defect_<Name>.md` (or `BergstromDomain_Defect_<Name>.md`). Once it's fixed:
fill in Fixed in, add a row to `docs/defect-log.md`, then delete this file (git keeps it).

---

## Steps to reproduce
1. As Uno User, open a password reset link and submit Reset Password with New password blank (Confirm password filled in or blank), skipping the browser's required check.
2. The site says "Password has been reset.", ends all Uno's sessions, and the old password still works.
3. Signed in as Uno, submit Change Password on Settings with the current password right and New password blank: "Password updated.", nothing changed.

## Expected behaviour
* Reset Password: back to the form with "Enter a new password."; password and sessions unchanged.
* Change Password: the Settings page again with "Password can't be blank"; password unchanged.

## Actual behaviour
* Both report success. A request spec on 2026-12-27 showed `302 /settings, notice "Password updated."` for blank and blank-with-confirmation.

## Evidence
* `app/controllers/passwords_controller.rb` `update` and `app/controllers/settings_controller.rb` `update_password` call `update(password: ...)` directly.
* The pending spec `spec/features/auth/reset_password_spec.rb:71` (`xit`, so it never ran).

## Notes
* Cause: `has_secure_password`'s `password=` ignores an empty string, and its confirmation check allows a blank password, so a user loaded from the database saves as valid with nothing changed.
* Fix: both actions refuse a blank `params[:password]` before updating.
* Regression specs: `spec/requests/passwords_spec.rb` and `spec/requests/settings_spec.rb` (Negative Path, blank with and without a confirmation), and the switched-on feature spec.
