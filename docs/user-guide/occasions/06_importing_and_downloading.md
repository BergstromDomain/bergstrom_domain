---
title: Importing And Downloading
app_section: event_tracker
supports_guest: false
supports_user: false
supports_content_creator: true
---

Content Creators and above can bring people and events in from a spreadsheet, and download them again. Both are under **Actions › Import & Export** in the left nav.

## Import People And Events

Upload a CSV file with one row per person and event, in these columns:

| First name | Last name | Event type | Event title | Event date |
| --- | --- | --- | --- | --- |
| Anna | Svensson | Birthday | Anna's Birthday | 1985-05-12 |

![Import People and Events: choose a CSV file, then Download CSV Template or Import](images/import.png)

Choose **Download CSV Template** for a file with the right headings and one example row for each Event Type. Replace or delete the example rows before importing. Left as they are, each one fails with an invalid date.

How each row is handled:

- **Event type** must match an existing Event Type. Capitals don't matter.
- **Person**: one of *your* people is reused when their full name is exactly the first and last name given, ignoring capitals. Someone with a middle name won't match. Otherwise a new person is created. Full names are unique on the site, so a row naming someone another user already has fails.
- **Event**: one of *your* events whose title matches gets this person added to it, and its date is left as it is. Otherwise a new event is created. Titles are unique on the site, so a row whose title another user's event already has fails. An import never changes other users' people or events.
- A row with **Event type**, **Event title** and **Event date** all empty imports just the person.
- **Event date** is written `YYYY-MM-DD`. Leave out the year, like `-05-12`, when you don't know it.
- Everything new is created as **Restricted** and owned by you. Change the Visibility afterwards if you want to share it.

Each row is imported on its own, so a bad row doesn't stop the rest. Afterwards the page shows how many rows were imported and lists each failed row with its row number and the reason.

## Download People And Events

Narrow the list with the same Basic or SQL filter as *Filtering People And Events*, then choose **Download CSV**. The file has the same columns as the import, one row for each person and event, ordered by last name, and only includes what you're allowed to see. It's named `BergstromDomain_Occasions_` followed by the date.

![Download People and Events: the filter, then Download CSV](images/download.png)

In the download, an event without a year has an **Event date** like `-05-12`, and a person with no events has empty event columns, so the file imports back as it is.
