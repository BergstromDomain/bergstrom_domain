---
title: Filtering People And Events
app_section: event_tracker
supports_guest: true
supports_user: true
supports_content_creator: true
---

**Filter People and Events** lists people together with their events, one row for each person and event. Someone with no events gets a row of their own with the event columns left empty. Only people and events you're allowed to see are included.

Choose **Apply Filters** to narrow the list and **Clear Filters** to start again. Click a column header to sort by it, and click it again to reverse the order.

## Basic

Dropdowns for **First Name**, **Last Name**, **Event Type**, **Event Title**, **Event Date** and **Classification**. The name, type and title dropdowns only list values that appear in your visible rows, and choices are combined with AND.

Things worth knowing:

- **Event Date** offers Today, This Week, This Month and This Year. Each covers the whole period and matches an event on its day and month, whatever its year, so a birthday later this month shows under This Month, and so does an event without a year. 29 February only shows in a year that has one. A person without events doesn't match an Event Date.
- **Classification** is the event's Visibility, and the table's Classification column shows it. A person without events has none, so they don't match a Classification. To filter on the person's Visibility, use `person_classification` in SQL mode.

![Filter People and Events: the Basic dropdowns, and one row per person and event](images/filter_basic.png)

## SQL

Write a query instead, for example:

```
first_name = "James" AND (event_type = "Birthday" OR title CONTAINS "Tour")
```

![An SQL query, last_name = "Lind" AND event_type = "Wedding", finding Erik and Maja at their wedding](images/filter_sql.png)

| Field | Example |
| --- | --- |
| `first_name`, `last_name` | `last_name = "Bergström"` |
| `event_type`, `title` | `title CONTAINS "wedding"` |
| `date` | `date >= "2000-01-01"` (the full date, year included; an event without a year has none) |
| `classification` | `classification = "contacts"` (the event's Visibility) |
| `person_classification` | `person_classification = "unrestricted"` (the person's Visibility) |

Combine conditions with `AND`, `OR` and brackets. `=`, `!=` and `CONTAINS` compare text without regard to case. Dates also take `>`, `<`, `>=` and `<=`. A query that can't be read shows an error under the box explaining what's wrong.
