---
name: block-secrets-edit
enabled: true
event: file
tool_matcher: Edit|Write|MultiEdit
conditions:
  - field: file_path
    operator: regex_match
    pattern: (^|/)(\.env(\.(?!example$|sample$|template$)[^/]+)?|config/master\.key|config/credentials\.yml\.enc|config/credentials/[^/]+|[^/]+\.pem)$
action: block
---

🛑 **Edit to a secrets file blocked** (`.env`, `config/master.key`, `config/credentials*`, `*.pem`)

These hold keys and passwords. Never write them yourself. Tell the user which value is needed and where, and let them add it, for example with `bin/rails credentials:edit` or by editing `.env` themselves. `.env.example` is allowed for documenting variable names (no real values).
