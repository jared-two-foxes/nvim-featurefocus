---
task_id: 29
title: Folding commands
phase: 7
priority: high
dependencies: 17,18,27
---
## Description
:FeatureFocusFold, :FeatureFocusFoldCallers, :FeatureFocusUnfold commands.
## Acceptance Criteria
- Fold non-focused, fold callers only, unfold all
- Stateful (remembers fold mode)
- Bang variant toggles
- Notify on no-symbol-focused
