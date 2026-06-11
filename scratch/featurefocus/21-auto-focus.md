---
task_id: 21
title: Auto-focus mode
phase: 5
priority: medium
dependencies: 19,20
---
## Description
When enabled, CursorMoved auto-triggers focus; per-window state.
## Acceptance Criteria
- enable/disable/toggle_auto_focus
- Per-window state (not global)
- When enabled, immediately focuses current symbol
- disable stops CursorMoved triggered focus
