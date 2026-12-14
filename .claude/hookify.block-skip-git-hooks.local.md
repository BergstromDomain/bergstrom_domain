---
name: block-skip-git-hooks
enabled: true
event: bash
tool_matcher: Bash
pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|exec|env|time|nice|command)\s+)(?:\w+=\S*\s+)*git(?:\s+-[Cc]\s+\S+)*\s+(?:commit\b(?:[^;&|\n"']|"[^"]*"|'[^']*')*?\s(?:--no-verify\b|-(?!-)[a-z]*n[a-z]*(?=\s|$))|(?:push|merge|rebase|am|cherry-pick|revert)\b(?:[^;&|\n"']|"[^"]*"|'[^']*')*?\s--no-verify\b|config\b(?:[^;&|\n"']|"[^"]*"|'[^']*')*?\score\.hookspath\s+(?!["']?\S*\.githooks/?["']?(?:\s|$))[^\s;&|]|config\b(?:[^;&|\n"']|"[^"]*"|'[^']*')*?\s--unset(?:-all)?\s+core\.hookspath\b)|(?:^|[;&|(`\n]\s*|\b(?:sudo|exec|env|time|nice|command)\s+)(?:\w+=\S*\s+)*git(?:\s+-C\s+\S+)*(?:[^;&|\n"']|"[^"]*"|'[^']*')*?\s-c\s+core\.hookspath=(?!["']?\S*\.githooks/?["']?(?:\s|$))
action: block
---

🛑 **Skipping the git hooks is blocked**

`--no-verify`, `git commit -n`, or pointing `core.hooksPath` away from `.githooks` skips the repo's
commit-msg check (the `<App>: <type>: <description>` format) and the pre-push check. CI's commit-lint
would then fail on the PR instead.

- Fix the commit message rather than skipping the check. The allowed apps are in `APPS=` in
  `.githooks/commit-msg`.
- If the hook rejects a message that looks valid, a worktree may be using another checkout's
  out-of-date hooks. Use `git -c core.hooksPath=.githooks commit …`, which is allowed.
- If you really need to skip a hook, ask the user to run the command themselves.
