---
task_id: 39
title: Toggle behavior polish
phase: 9
priority: low
dependencies: 27,04
---
## Description
Robust enable/disable/toggle in init.lua. Clean teardown.
## Acceptance Criteria
- M.enable/disable/toggle(bufnr) functions
- Double-enable no-op, double-disable no-op
- Disable restores original foldmethod
- Disable clears all extmarks, autocmds, keymaps
