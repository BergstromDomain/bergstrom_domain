# DEFECT

* Title: Delete Account, Reject and Suspend act without asking for confirmation
* App: Main
* Source: Manual testing (found by Claude while planning Core Snags group 13: the pending "cancels the deletion confirmation" spec, Snag #153)
* Found in: main at 5496d4c, development and CI (js driver)
* Severity: Major (proposal): Reject permanently deletes a registration on one click
* Status: Open
* Fixed in:

File it as `active/<Brand>_Defect_<Name>.md` (or `BergstromDomain_Defect_<Name>.md`). Once it's fixed:
fill in Fixed in, add a row to `docs/defect-log.md`, then delete this file (git keeps it).

---

## Steps to reproduce
1. As Uno User, open Settings (`/settings`) and click **Delete Account**.
2. No confirm dialog opens: Uno's account is suspended at once and the browser lands on Home.
3. As Sam SysAdmin, open a pending user's page under User Management and click **Reject**, or an active user's page and click **Suspend**: the same, no dialog, the action runs.

## Expected behaviour
* The site's Confirm Dialog opens with the button's message ("This will suspend your account. Are you sure?", "Reject and permanently delete this registration?", "Suspend <name>?").
* Cancel (or Escape) leaves the account as it was and stays on the page; Confirm runs the action as today.

## Actual behaviour
* The action runs straight away. A throwaway js check on 2026-12-27 clicked Delete Account as Uno: no dialog opened, Uno was suspended, and the page was `/`.

## Evidence
* `app/views/settings/show.html.erb:177-187`, `app/views/system_admin/users/show.html.erb:119-128` and `:133-142`: each `button_to` has `turbo_confirm:` and `turbo: false`.
* The pending spec `spec/features/settings/show_settings_spec.rb:224` (xit since the settings page was built, so nothing ever caught it).

## Notes
* Likely cause: `data-turbo-confirm` is read by Turbo only for forms Turbo submits (`confirm_dialog_controller.js:14` sets `Turbo.config.forms.confirm`). `turbo: false` makes the browser submit the form itself, so Turbo never asks. The three buttons date from the first settings and User Management pages (6778dd6), before the Confirm Dialog.
* Fix: remove `turbo: false` from the three buttons, so Turbo submits them and asks first. Approve and Reactivate keep `turbo: false` (they have no confirm).
* Regression specs (js, in their own files): Cancel keeps the account (Delete Account, Reject, Suspend); Confirm still runs the action through Turbo (Delete Account, Suspend).
* Lesson: `turbo_confirm` and `turbo: false` together never ask. A spec could guard it: no view has both (proposal, case D6 in the group 13 test design).
