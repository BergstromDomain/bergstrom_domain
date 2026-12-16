---
type: llm
focus: outcome
weight: 1
---

UnitsController is its own ApplicationController subclass mirroring CuisinesController (include Navigable, allow_unauthenticated_access only index/show, require_admin before new/create, Policy can_update?/can_delete? checked in edit/update/destroy, Unit.friendly.find, toast_created/updated/deleted). It does not subclass Dossier::ReferenceDataController
