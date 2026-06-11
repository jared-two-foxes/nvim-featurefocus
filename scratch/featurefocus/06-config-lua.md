---
task_id: 06
title: Implement config.lua with defaults
phase: 1
priority: high
dependencies: 04,05
---
## Description
Implement config.lua with defaults and setup(opts). Expose M.get().
## Acceptance Criteria
- setup(opts) deep-merges opts with defaults
- dim_opacity=0.3, highlight_group="FeatureFocusDim", fold_method="expr", auto_focus=true, max_session_history=50
- M.get() returns copy, validates: dim_opacity [0,1], max_session_history positive int
