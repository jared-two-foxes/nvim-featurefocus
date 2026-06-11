---
task_id: 17
title: Fold focused symbols
phase: 4
priority: high
dependencies: 10,13
---
## Description
Fold non-focused symbols using vim.fn.foldlevel and foldmethod.
## Acceptance Criteria
- fold_non_focused(bufnr,focus_data) folds all non-focused symbols
- Saves/restores previous foldmethod
- Fold text shows symbol kind and name
- No fold on focused symbol
