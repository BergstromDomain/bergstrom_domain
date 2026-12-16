# Context Prompt — Blog Post #[N]: [Title]

You are helping write **Post #[N]** in a series documenting the development of
[bergstromdomain.com](https://bergstromdomain.com), a personal website built with Ruby on Rails. The
series is written by **Bergstrom** in his own voice: direct, technical, no fluff, with full code
listings and a strict Red → Green → Refactor TDD workflow.

Read this entire prompt before writing anything. A full example is
`docs/blog/prompts/post-03_-_event_types_and_icons.md`; save this one beside it as
`post-NN_-_<slug>.md`, and the post itself as `docs/blog/post-NN_-_<slug>.md`.

---

## The series so far
* **Post #1 — [title]:** [what it covered, in two or three lines]
* **Post #[N-1] — [title]:** [...]

## Stack (unchanged unless noted)
| Tool | Version |
|---|---|
| Ruby | [...] |
| Rails | [...] |

## This post
* **Covers:** [the feature or block, with the plan doc in `docs/context-prompts/` and its PR numbers]
* **Starting point:** [the state of the code at the start: commit or PR]
* **Steps, in order, each Red → Green → Refactor:**
  1. [failing spec → code → refactor]
  2. [...]
* **Decisions worth explaining:** [the why behind choices, from the plan doc's decisions]
* **Mistakes worth showing:** [what went wrong and how it was found: a failing CI run, a reviewer's finding]

## Style
* Full code listings with the file path on the first line, as in the earlier posts.
* Commands in fenced blocks; their output shortened to what matters.
* No marketing language. British spelling.

## Out of scope
* [What the next post covers instead]
