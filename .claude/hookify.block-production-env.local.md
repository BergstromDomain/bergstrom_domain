---
name: block-production-env
enabled: true
event: bash
pattern: (?:(?:^|[;&|(`\n]\s*|\bexport\s+|\benv\s+)(?:\w+=\S*\s+)*(?:RAILS_ENV|RACK_ENV)=[\"']?production\b|(?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command)\s+)(?:\w+=\S*\s+)*(?:\S*/)?(?:bundle\s+exec\s+)?(?:bin/)?(?:rails|rake)\b[^;&|\n]*\s(?:-e|--environment)[=\s]+production\b)
action: block
---

🛑 **Production environment command blocked**

Commands must never run against `production` from a Claude session. Use development or `RAILS_ENV=test`. If something genuinely needs to run in production, describe it and let the user run it themselves.
