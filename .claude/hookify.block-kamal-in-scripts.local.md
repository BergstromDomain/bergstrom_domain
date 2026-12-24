---
name: block-kamal-in-scripts
enabled: true
event: file
tool_matcher: Edit|Write|MultiEdit
conditions:
  - field: file_path
    operator: regex_match
    pattern: ^(?!(?!.*/\.\.(?:/|$))(?!.*(?:^|/)(?:bin|script|lib/tasks|\.kamal/hooks)/(?:.*/)?(?:docs|\.github/workflows|\.claude/hooks/tests)/).*(?:^|/)(?:docs|\.github/workflows|\.claude/hooks/tests)/)(?:.*(?:^|/)(?:bin|script|lib/tasks|\.kamal/hooks)/.+|.*\.(?:sh|bash|zsh|rb|py|rake)|(?:.*/)?(?:Rakefile|Procfile[^/]*))$
  - field: content
    operator: regex_match
    pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command|nohup|bundle\s+exec|bash|sh|xargs(?:\s+-\S+)*)\s+)(?:\w+=\S*\s+)*(?:\S*/)?kamal(?:\s|$|[;&|)`])|(?:^|[\s;&|(`'"{!=\[])(?:\S*/)?kamal(?::\S+)?["'`)]?(?:\s|\\\n|,)+(?:-\S+(?:\s+[^-\s]\S*)?\s+)*["']?(?:deploy|redeploy|setup|rollback|app|server|accessory|proxy|config|env|secrets|lock|prune|build|registry|init|remove|upgrade|downgrade|audit|details|console|shell|logs|dbc)(?=\s|$|[;&|)`'"])
action: block
---

🛑 **Kamal command in a script blocked**

A script, binstub, rake task or Kamal hook that runs a Kamal command would deploy or reach the
server the moment someone runs it, which gets round the block-kamal rule (Snag #77, decided
2026-12-25). Claude never deploys and never runs anything on a server, directly or through a file.

Write the command into a runbook under `docs/` for Nik instead (see the deploy-readiness skill).
Left out on purpose: `docs/` (runbooks), `.github/workflows/` (the planned deploy workflow, which
only runs after Nik approves it) and `.claude/hooks/tests/` (the rules' own test cases), but not
when the path has a `..` or the folder sits inside `bin/`, `script/`, `lib/tasks/` or `.kamal/hooks/`.

The content pattern is block-kamal's own; a test fails when the two differ. Its offline tests:
`python3 .claude/hooks/tests/block-kamal-in-scripts.test.py`.
