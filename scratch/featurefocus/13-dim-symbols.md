---
task_id: 13
title: Dim non-focus symbols
phase: 3
priority: high
dependencies: 07,10
---
## Description
Core dim effect using nvim_buf_set_extmark with FeatureFocusDim highlight.
## Acceptance Criteria
- M.apply_focus(bufnr,focus_data) dims all lines except focused line
- References/callers not dimmed
- M.clear_focus(bufnr) removes all dim extmarks
- Lines outside buffer range silently ignored
- Clear before re-apply
