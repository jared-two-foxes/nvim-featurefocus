---
task_id: 16
title: Status line integration
phase: 3
priority: medium
dependencies: 10,13
---
## Description
Provide M.statusline_data() showing current focus state.
## Acceptance Criteria
- Returns formatted string:  symbol (refs:3, callers:2)
- Empty string when no focus
- Works with both stl and statusline options
- Per-window focus state
