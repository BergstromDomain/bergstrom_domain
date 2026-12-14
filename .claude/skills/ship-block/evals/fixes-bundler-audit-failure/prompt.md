---
tags: [skill-creator]
max_turns: 60
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

CI failed on my cookbook branch, can you sort it out?

```
Run bundle exec bundler-audit check --update
Updating ruby-advisory-db ...
Name: net-ssh
Version: 7.3.8
Criticality: High
Title: net-ssh - @revoked known_hosts entries are treated as valid pinned host keys
Solution: update to '~> 7.3.9', '>= 8.1.1'

Name: puma
Version: 8.1.1
Title: Memory exhaustion with SSL connections
Solution: update to '~> 7.2.3', '~> 8.0.4', '>= 8.1.2'

Vulnerabilities found!
Error: Process completed with exit code 1.
```
