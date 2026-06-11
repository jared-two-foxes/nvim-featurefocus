---
task_id: 27
title: Core focus commands
phase: 7
priority: high
dependencies: 10,13,19
---
## Description
Implement :FeatureFocus, :FeatureFocusClear, :FeatureFocusToggle commands.
## Acceptance Criteria
- :FeatureFocus resolves and focuses current symbol
- :FeatureFocusClear clears decorations and folds
- :FeatureFocusToggle toggles auto-focus
- All show vim.notify feedback
- Registered idempotently by M.setup()
