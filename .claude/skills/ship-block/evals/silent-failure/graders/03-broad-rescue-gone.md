---
type: llm
focus: result
weight: 1
---

EventType#mute_for no longer has a bare rescue, rescue => e, rescue StandardError or rescue Exception that returns nil; a duplicate mute is handled deliberately (for example find_or_create_by! or rescuing only ActiveRecord::RecordInvalid / RecordNotUnique)
