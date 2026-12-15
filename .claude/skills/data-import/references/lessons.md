# Lessons from the two Dossier imports (2026-12-05 and 2026-12-08)

Both imports followed this routine by hand and ended with 0 differences in their check reports.
These are the rules they taught, written without their data. Each says what went wrong (or nearly
did) and what to do.

## Order of operations

1. **Create what others point to first.** Reference data and organisations, then the records that
   belong to them, then the link rows. Sort a block's operations by type (referenced → referencing
   → links) and keep the source order within each type. Applying in file order failed when a row
   linked to an organisation that a later row created.
2. **Map plan keys to new IDs, and use the map.** A later block refers to a record an earlier
   block created by its plan key (a keys file: `org:<key>` → ID), not by looking it up by name
   again. A second name look-up can find a different record, or none.
3. **A parent whose validation depends on its children is saved after them.** An engagement's
   dates must contain its assignments' dates. Moving both in one block failed whichever was saved
   first. Save the parent after the children in the same transaction, then validate every touched
   parent and child before the commit.

## Values

4. **Dates keep their precision.** `YYYY-MM-DD` is a day, `YYYY-MM` a month, blank or `current` is
   open-ended. Never invent a day for a month. Refuse any other format, with the line number.
5. **Titles aren't names.** Strip honorifics (Dr, Mr, Mrs, Ms, Prof, with or without a full stop)
   before splitting a person's name into first, middle and last. One import stored "Dr" as a first
   name and needed a correction after the block. The model has no title field, so the title is
   dropped and listed as a note.
6. **Match existing records the way the model does.** Case-insensitive, whitespace squished;
   for people also accent-insensitive with nicknames in brackets dropped. A near match (a
   similar name, a different spelling) is a question for Nik, never an automatic link.
7. **A value the model has no field for is listed, not stored elsewhere.** "Can't map: X" beats
   squeezing it into a description.
8. **A referenced file that isn't there is listed.** Create the record without it and say so;
   don't substitute a similar file without asking.
9. **Unknown referenced values are listed, not created.** A skill, role or location the target
   doesn't have is created only when the plan says so for that row.

## Safety

10. **Refuse the wrong database in the script itself.** The apply scripts started with
    `abort unless Rails.env.development?`. The database name is checked too: never `_test`.
11. **Refuse a block that's already applied.** The log is checked before the transaction opens.
12. **The dry run is the real run, rolled back.** Same code path, one transaction,
    `raise ActiveRecord::Rollback` at the end. Inside another transaction use
    `transaction(requires_new: true)`: a plain nested transaction ignores `ActiveRecord::Rollback`
    (`Dossier::Import` has the same note).
13. **Held-back rows are decisions, not omissions.** A row waiting for Nik's answer is `refuse`
    with the reason "held: waiting for Nik", and stays visible in the log.
14. **Never-link lists are enforced in code.** When Nik says a person (or record) must never be
    linked, the apply refuses it, whatever the plan says.
15. **A link table without soft delete can't be cleaned up by an import.** One import removed wrong
    partner rows (and their staff rows) with `destroy!`, snapshotting each row into the log. Under
    this routine any hard delete is BLOCKING: raise it with Nik as a separate decision, outside
    the import.
16. **Read-only dumps are really read-only.** Dumps for comparison ran inside
    `SET TRANSACTION READ ONLY`; the verifier adds `while_preventing_writes`.
17. **Check against the database, not against the plan.** The final check re-read the source
    files and compared them with a dump taken after the import, record by record, plus a dump from
    before for the counts. That's the import-verifier's job now.
18. **Back up outside the transaction, before the first block, and write the restore command into
    the log.** The backup and the restore command were the first lines of both import logs.
