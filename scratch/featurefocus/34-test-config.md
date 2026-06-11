---
task_id: 34
title: Tests for config.lua
phase: 9
priority: high
dependencies: 06
---
## Description
Unit tests using plenary/busted for config.lua.
## Acceptance Criteria
- Default values, user opts override, unknown opts ignored
- dim_opacity clamped [0,1], max_session_history validated
- M.get() returns copy (mutating does not affect internals)
- All pass with PlenaryTest
