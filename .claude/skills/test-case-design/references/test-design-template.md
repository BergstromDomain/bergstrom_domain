# Test design template

Paste this under `# TEST DESIGN` in the planning doc, one `## Block <N>` section per block. Keep it in plain Markdown so the user can edit it.

```markdown
## Block <N>: <name>

### Scope
Resources: <Engagement, Assignment …>. Actions: Create, List, Show, Edit, Delete, <Restore, Import …>.
States: <draft/published, kept/deleted, classification …>. Not applicable: <e.g. "no List: shown only on its parent's page">.

### Persona × action matrix
| Action | Gary | Uno/Ulrika | Charlie (owner) | Chris (other CC) | Curtis | Adam | Sam |
|---|---|---|---|---|---|---|---|
| Create | sign-in redirect | Not authorised | ✔ | ✔ (own) | ✔ (own) | ✔ | ✔ |
| List | unrestricted only | + contacts if connected | all own | only visible | … | all | all |
| Show | … | … | … | … | … | … | … |
| Edit | … | … | own | Not authorised (Charlie's) | … | any | any |
| Delete | … | … | own → soft delete | Not authorised | … | any | any |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Creates an Engagement and shows it with a toast | Charlie | an Organisation | Create An Engagement › fill › Create | on its page; "… has been successfully created" | feature · spec/features/dossier/engagements_spec.rb |

### Negative Path
| N1 | Refuses Gary on New, redirecting to sign in | Gary | — | visit new path | sign-in page | request · spec/requests/… |

### Alternative Paths
| A1 | … |

### Edge Cases
| E1 | … |

### Assumptions and open questions
- <anything the plan didn't settle, and what the tests assume>
```

Phase 2 adds a section in the same format:

```markdown
### White-box (Phase 2)
| W1 | Keeps the Engagement when the import's employer is unknown | … | branch: import.rb:162 `if engagement.employer` false |
```

## Worked example (excerpt): Assignment soft delete, PR #114

| ID | Test | Persona | Expected | Level |
|---|---|---|---|---|
| H1 | Deleting hides the Assignment, with an info toast naming Deleted Assignments | Charlie | redirected to its Engagement; `deleted_at` set | feature |
| H2 | Restores a deleted Assignment with its Achievements | Charlie | row gone from Deleted Assignments; Achievements back | feature |
| N1 | Hides a deleted Assignment from the Timeline, Achievements and its own page | Charlie | not listed; own page redirects | feature |
| N2 | Doesn't show Charlie's deleted Assignments to Chris | Chris | empty state | feature |
| N3 | Doesn't let anyone add Colleagues to a deleted Assignment | Charlie | redirected, Not authorised | feature |
| A1 | Lists an Assignment whose Engagement is deleted under Deleted Engagements, not Deleted Assignments | Charlie | empty state | feature |
| E1 | Won't restore an Assignment that no longer fits its Engagement's dates | Charlie | alert; still deleted | feature |
| E2 | Purges after 30 days, moving Training up to the Engagement | — | Achievements gone; Training on Engagement | job |
| E3 | Re-import doesn't duplicate a deleted Assignment | Adam | nothing created | service |
