# TASK
Add Gift Ideas to Occasions: a list of present ideas per Person, so birthdays and weddings are easier.

# FEATURE DESCRIPTION
* A Gift Idea belongs to one Person and has a Title (required, max 120 characters), an optional
  Price (positive, in SEK), an optional URL (http/https) and a Status: Idea, Bought or Given.
* A Person's page gets a "Gift Ideas" panel listing their ideas, newest first, with
  "Add Gift Idea", and Edit / Delete on each row.
* My Gift Ideas (left nav, VIEWS › People) lists every Gift Idea the signed-in user added,
  grouped by Person.
* Deleting is a hard delete behind the Confirm Dialog.
* Titles must be unique per Person, ignoring case.

# PERMISSIONS MATRIX
| Action | Visitor | App User | Content Creator | Admin | Sys Admin |
|---|---|---|---|---|---|
| See a Person's Gift Ideas | ✘ | ✘ | own only | ✔ | ✔ |
| Create / Edit / Delete | ✘ | ✘ | own only | ✔ (any) | ✔ (any) |

Gift Ideas are always private to their author (and Admins), whatever the Person's classification.

# DEVELOPMENT BLOCKS
## Block 1 — Gift Ideas CRUD
Model, Person page panel, New/Edit/Delete, My Gift Ideas.
