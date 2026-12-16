# TASK
* Plan a rewrite of the Likes feature, to be shared across apps (Chronicle today; Cookbook and
  future apps going forward)
* **Confirmation gate:** before starting a new development block, summarise what you know so far
  (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open
  design questions before progressing. Do not skip ahead to implementation on an unconfirmed
  block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor),
  the four-section spec structure (Happy / Negative / Alternative / Edge), the
  `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop →
  rspec pre-push chain. Flag it explicitly if this feature needs an exception to any of these.

---

# FEATURE DESCRIPTION
* The 'Likes' functionality was updated to support multiple apps - Done
* During the design, I changed the label in the Meta data fram on the show page to 'Reactions'

* A few updates required, Browse is still using both Likes and Smiles >> To be replaced by 'Reactions'
* Basic filter to be updated to include 'Likes' 
* Design Question: Given that the user only sees 'Reactions' should the backend be updated before additional apps start to use the feature?


---

# SCOPE

---

# DESIGN GUIDELINES
- Use existing design system tokens/components rather than introducing new ones — flag if this
  rewrite genuinely needs a new token/pattern.
- Consistent with [[toast_feature_shipped]] (`Toastable`) if any user-facing success/error
  feedback is needed for a Like action — unlikely given it's currently a silent inline toggle,
  but confirm.
- **Resolved 2026-09-19:** the Comments generalization is a separate, later feature — spun out
  into `docs/context-prompts/active/Update_Feature_-_Comments.md` — not something Likes is paired
  with or blocked on. Likes proceeds with its own `belongs_to :likeable, polymorphic: true`
  conversion now, independently. (That doc notes Likes' shape as a precedent Comments may want to
  mirror, but the reverse dependency does not exist.)

---

# BEHAVIOUR SPEC
