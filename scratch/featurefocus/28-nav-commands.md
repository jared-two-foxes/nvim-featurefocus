---
task_id: 28
title: Navigation commands
phase: 7
priority: high
dependencies: 12,20,27
---
## Description
:FeatureFocusNext, :FeatureFocusPrev, :FeatureFocusBack, :FeatureFocusForward.
## Acceptance Criteria
- Wrap at file boundaries for next/prev
- Back/forward navigate history linked list
- Count prefix supported (3:FeatureFocusNext)
- vim.notify on success/failure
