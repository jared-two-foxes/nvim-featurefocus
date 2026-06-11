---
task_id: 23
title: Markdown context export
phase: 6
priority: medium
dependencies: 10,20
---
## Description
Export focus context as structured Markdown document for AI assistants.
## Acceptance Criteria
- Sections: Feature Focus header, Active Symbol, Recent History, Surrounding Context
- Reads buffer via nvim_buf_get_lines
- Returns nil if no active session
- Surrounding context: 10 before, 5 after
