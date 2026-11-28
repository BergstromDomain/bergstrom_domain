# Dossier: Engagement Changes

## Decisions (2026-11-18)

1. **Bench only inside Permanent Employment.** A Contractor, Consultant or Personal Engagement
   has no bench time on the Timeline or on its own page. Gaps between Engagements stay as they are.
2. **Header is the organisation.** The Timeline card title and the Engagement page's `h1` show
   the employer's name ("Northwind Testing"). The Position Title stays in the page's details.
   Toasts, Deleted Engagements, the delete confirmation and links from Assignments keep
   "Test Manager at Northwind Testing".
3. **Experience totals.** Career and the Employer and Employment Type slices count a permanent
   Engagement whole (bench included). A non-permanent one counts only its Assignments' dates.
   One with no Assignments counts whole.
4. **Assignment name without a Project falls back to its Role**, which falls back to the
   Engagement's Position Title: "Contoso Mining - Test Manager".

# DEVELOPMENT BLOCKS

## Block 1: Timeline and Engagement page
* Bench rows only for Permanent Employment (decision 1)
* Organisation as the card title and `h1` (decision 2)

## Block 2: Experience totals
* Permanent counted whole, others by Assignment dates (decision 3)
* Assignment name fallback (decision 4)

# TEST DESIGN

## Block 1

### Happy path
* Charlie sees "Northwind Testing" as the Timeline card title
* A permanent Engagement shows its bench rows

### Negative path
* A Contractor Engagement shows no bench rows
* Gary Guest can't open the Timeline

### Alternative path
* An Engagement without Assignments still shows on the Timeline

### Edge cases
* An Engagement that ends on the day the next starts shows no gap
