---
task_id: 15
title: Sign column markers
phase: 3
priority: high
dependencies: 10,13
---
## Description
Sign column markers via sign_place for quick visual scanning.
## Acceptance Criteria
- FeatureFocusRef (->), FeatureFocusCaller (=>), FeatureFocusFocus (>>) signs
- Defined via vim.fn.sign_define, placed via vim.fn.sign_place
- Cleared by M.clear_focus
- Priority 20 to stay above diagnostics
- Namespaced names
