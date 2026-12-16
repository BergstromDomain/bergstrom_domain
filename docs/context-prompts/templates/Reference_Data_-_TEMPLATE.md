# REFERENCE DATA

* App: [brand, e.g. Cookbook] (technical name: [Recipes])
* Type: [e.g. Cuisines]
* Model: [e.g. `Cuisine`, table `cuisines`]
* File: `docs/reference-data/<app>/<type>.csv` (+ `logos/` if the type has images)
* Status: [Planned | CSV ready | In reference:load | Loaded in PROD]

The catalogue records an app needs before real content can be created against it. Users pick them
from a list; admins manage them. They're loaded with `reference:load` and the data-import skill. File
this as `active/<Brand>_ReferenceData_<Type>.md`; archive it once the data is in PROD.

---

## Columns
| CSV header | Attribute | Type | Rules (from the model's validations) |
|---|---|---|---|
| Name | `name` | string | required, unique ignoring case |
| [Icon] | [`icon`] | [Lucide icon name] | [validated against `LucideRails::IconProvider`] |
| [Sort Order] | [`position`] | integer | |
| [Training] | [`training`] | Yes/No → boolean | blank → nil |

## Key
* Rows are found or created by: [`name`, ignoring case and surrounding spaces | `city` + `country` | …]

## Images (if any)
* Column: [e.g. `Logo Filename`] → attached to [`logo`] from `docs/reference-data/<app>/logos/`
* Size and format: [...]

## Rows
* How many, and where they come from: [dev database / a list / public source]. No personal data:
  the repo is public.

## reference:load
* The `ReferenceDataLoader::SOURCES` line for this type (key, column mapping).
* Add Yes/No columns to `YES_NO` and whole-number columns to `INTEGERS` if new.
* A Happy Path row-count check in `spec/services/reference_data_loader_spec.rb` (H2).
* The README's "Current contents" table: one row, and the new total.

## Pages (if the type is new)
* Admin CRUD under the app's left nav "Reference Data" header, at the narrow reference-data width.
* User Guide: `docs/user-guide/<app>/NN_managing_<app>_reference_data.md`.

## Open questions
1. [...]
