---
task_id: 18
title: Fold caller regions
phase: 4
priority: high
dependencies: 10,17
---
## Description
Fold only caller symbol regions (sub-mode triggered by FeatureFocusFoldCallers).
## Acceptance Criteria
- fold_callers_only folds only callers, focused + refs unfolded
- M.unfold_all clears regardless of mode
- Remembers fold mode for restore
- Returns fold mode string
