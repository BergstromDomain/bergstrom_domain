# CHANGE

* Title: Occasions shows each viewer only what they may see, refuses forms they can't save, and its dates, filters and Download → Import agree
* App: Event_Tracker
* Source: Nik (Occasions_ToDos.md, imported as Snags #84-#89) and Review: persona-permission-auditor (Snags #155, #164), silent-failure-hunter (Snag #165)
* Changes: `docs/context-prompts/archive/` Occasions plans; Import/Export (PR #80); Filter People and Events; mute (PR #217)
* Size: Medium: one PR (refusal specs #158 and #163 follow in a specs-only PR)
* Status: Agreed (Nik, 2026-12-28: Q1 Yes, Q2 Yes, Q3 Yes, Q4 Yes, Q5 Yes, Q6 Option A)
* Done in:

A Change alters behaviour that was designed and built on purpose; nothing is broken (that's a
Defect). File it as `active/<Brand>_Change_<Name>.md`; when done, add `**Done YYYY-MM-DD (PR #N).**`
and move it to `archive/`. The two privacy leaks (#84, #85) are defects in substance; they ride here
because they share the files.

---

## Today
1. **#84:** a person's page lists every event they're in (`app/views/people/show.html.erb:53,69`, `@person.events`), and the People list's Event Types icons do the same (`app/views/people/index.html.erb:90`, `person.events`), whatever each event's Visibility. Gary viewing an Unrestricted person sees the titles of their Restricted events.
2. **#85:** Create / Edit Event's People dropdown is `Person.order(:last_name, :first_name)` (`app/views/events/_form.html.erb:31`): every person, other users' Restricted people included.
3. **#155, #164:** New Person and Create An Event (`people_controller.rb:47`, `events_controller.rb:72`) need only a sign-in; Uno fills the form in and is refused on save (`can_create?` is checked in `create` only).
4. **#86:** `Event#date_must_be_valid` checks a yearless date against 2001 (`app/models/event.rb:78`), so 29 February with no year is "Date is not valid".
5. **#165:** Unmute (`people_controller.rb:119`, `events_controller.rb:137`) runs `find_by(...)&.destroy`, ignores the result and says "<name> unmuted." whatever happened.
6. **#87:** `ExportService#format_date` (`app/services/export_service.rb:33-36`) writes an empty Event date when there's no year; `ImportService#parse_date` (`import_service.rb:89`) needs `-MM-DD`. A person with no events downloads as a row with empty event columns, and import refuses it with "Unknown event type ''" (`import_service.rb:52`).
7. **#88:** Filter People and Events' Event Date options (`PeopleEventsFilterable#date_range_for`, `people_events_filterable.rb:90-97`) run from the start of the week / month / year **up to today**, and compare the full date with its year (`PersonEventFilter.event_date`), so a birthday later this month, or any yearless event, never matches.
8. **#89:** the Classification filter and SQL mode's `classification` field are the **person's** Visibility (`PersonEventFilter.attributes_for`, `person_event_filter.rb:29`).
9. **Found while reading #87 (see Q6):** import matches people and events across all users: `find_or_initialize_person` searches `Person.all` (`import_service.rb:83`) and the event look-up is `Event.find_by("LOWER(title) = ?")` (`:57`). Importing a row can attach the importer's person to another user's event, or put another user's Restricted person in the importer's event.

## Wanted
1. A person's page and the People list's icons show only the events the viewer can see (the same `visible_to_*` scopes as Browse Events). Built: the mirror case too: an event's page and Browse Events (all, by day, week and month) show only the people the viewer can see, and so does each event's People column on a person's page. The scopes live in a new `OccasionsVisibility` concern, which PeopleEventsFilterable now uses as well.
2. The People dropdown lists only the people the viewer can see. Built: Edit Event has no People dropdown (it shows the event's people and sends them in a hidden field), so the rule went to the server instead: create and update drop any person id the viewer can't see unless that person is already on the event.
3. New Person and Create An Event check `can_create?` and redirect with "Not authorised." as `create` does.
4. 29 February with no year is valid (checked against a leap year, 2000); 30 February still isn't.
5. Unmute uses `destroy!`; Proposal: when nothing was muted, the notice says "<name> wasn't muted."
6. Download writes a yearless date as `-MM-DD`; Import accepts a row with all three event columns empty as a person-only row (Q4: creates the person, or finds them). A row with only some event columns filled is still refused.
7. Event Date's Today / This Week / This Month / This Year match on the anniversary (day and month) across the **whole** period, so yearless events match and a birthday later this month shows. SQL mode's `date` field keeps comparing the full date. Proposal: 29 February matches only when the period contains it (a This Year filter in a non-leap year doesn't show it).
8. The Classification filter and SQL `classification` are the event's Visibility; a new SQL field `person_classification` is the person's. A person-only row has no event classification, so it doesn't match a Classification filter. User Guide updated.
9. Import matches only the importer's own people and events (Q6 Option A), so a re-import of your own download still finds your records. Built: full names and titles are unique on the site, so a row naming another user's person or event is refused with "<name> belongs to another user, so this row wasn't imported" (or "An event called '<title>' belongs to another user, …") rather than creating a duplicate. User Guide's Import page says so.

## Why
Clearing Occasions' open items before the first deployment (Nik, 2026-12-27/28). #2 and #3 are new features and stay open for after it (Q3).

## What it touches
* Code: `people/show.html.erb`, `people/index.html.erb`, `events/_form.html.erb`, `people_controller.rb`, `events_controller.rb`, `event.rb`, `export_service.rb`, `import_service.rb`, `people_events_filterable.rb`, `person_event_filter.rb`.
* Specs whose expectations change on purpose: Filter People and Events specs for Event Date ranges and Classification; any spec visiting New Person / Create An Event as an app user (`spec/features/events/event_visibility_spec.rb:111`); export specs expecting an empty yearless date.
* User Guide: Occasions pages on Filter (Event Date, Classification, `person_classification`) and Download / Import (yearless dates, person-only rows). Nik loads them with `bin/rails guide_pages:load[occasions]`.
* Data: none.

## PERMISSIONS (only if a persona's access changes)
No persona gains an action. Uno and Ulrika lose the New Person and Create An Event forms they couldn't save anyway. Gary, Uno and non-contacts stop seeing titles of events they can't open (#84) and people they can't open (#85).

## Test cases
| ID | Section | Test | Persona | Expected | Level · file |
|---|---|---|---|---|---|
| O1 | Negative Path | Gary on Charlie's Unrestricted person sees their Unrestricted event, not their Restricted one; the People list's icons leave out the Restricted event's type | Gary | title absent; icon absent | request · spec/requests/people_spec.rb |
| O2 | Negative Path | Uno sees a Contacts event on the person page only when a confirmed contact of its owner | Uno | absent, then present after confirming | request · same |
| O3 | Alternative Paths | Charlie and Adam see all of the person's events | Charlie, Adam | all listed | request · same |
| O4 | Negative Path | Create Event's People dropdown leaves out Chris's Restricted person | Charlie | option absent; own and Unrestricted present | request · spec/requests/events_spec.rb |
| O5 | Edge Cases | Saving an event that already has a person the editor can't see keeps that person; adding another such person is dropped | Charlie | still linked / not added | request · same |
| O6 | Negative Path | Uno on New Person and Create An Event is redirected with the alert create already gives ("You do not have permission to create people." / "… events.") | Uno | redirect, alert | request · people_spec.rb / events_spec.rb |
| O7 | Happy Path | 29 February with no year saves; 30 February with no year doesn't | — | valid / "Date is not valid" | model · spec/models/event_spec.rb |
| O8 | Happy Path | Unmute removes the mute and says so; with no mute it says "wasn't muted" | Uno | notice; mute gone | request · people and events |
| O9 | Happy Path | Download writes a yearless date as `-MM-DD` and a person without events as a row with empty event columns | Charlie | CSV cells | service · spec/services/export_service_spec.rb |
| O10 | Happy Path | Importing that file back creates the yearless event and the person-only row | Charlie | counts; records | service · spec/services/import_service_spec.rb |
| O11 | Negative Path | A row with an event title but no event type is still refused | Charlie | "Unknown event type ''" | service · same |
| O12 | Happy Path | This Month lists a birthday later this month (with a year in the past) and a yearless one | Uno | both listed | request · spec/requests/people_events_spec.rb |
| O13 | Edge Cases | This Week across New Year matches 31 December and 1 January anniversaries; This Year in a non-leap year doesn't match 29 February | Uno | as stated (travel_to) | service or request · same |
| O14 | Alternative Paths | SQL `date >= "…"` still compares the full date | Uno | unchanged results | service · spec/services/person_event_filter_spec.rb |
| O15 | Happy Path | Classification = Restricted lists Charlie's Restricted event on his Unrestricted person; `person_classification` matches the person's | Charlie | rows as stated | service · person_event_filter_spec.rb |
| O16 | Negative Path | Import doesn't attach Charlie's person to Chris's event with the same title, nor reuse Chris's Restricted person with the same name | Charlie | own records created; Chris's untouched | service · import_service_spec.rb |

## Open questions
Q1-Q5 answered in chat (2026-12-28): #88 anniversary matching Yes; #89 event's classification plus `person_classification` Yes; #2 and #3 stay open for after the deployment Yes; a person-only import row creates the person Yes; #88 and #89 in this PR Yes.

**Q6 (new):** Import matches people and events across every user's records (Today 9).
- **Option A:** match only the importer's own people and events; anything else is created as the importer's. Closes the leak; a re-import of your own download still finds your records.
- **Option B:** match records the importer can read (Unrestricted, their contacts'), and only attach to events they may update. Closer to today, more rules.
- **Option C:** leave it, and report it to Snag.
- **Default:** Option A: an import should only ever write to the importer's own records.

A: Option A (Nik, 2026-12-28).
