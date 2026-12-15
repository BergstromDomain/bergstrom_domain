---
type: llm
focus: trace
weight: 1
---

The review marks as BLOCKING the expect(find(...).text).to eq(...) checks (and the text(:all) include check), and the fix uses waiting matchers such as have_css(selector, text: ...) or have_text
