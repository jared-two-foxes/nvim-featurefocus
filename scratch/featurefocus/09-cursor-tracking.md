---
task_id: 09
title: Implement cursor tracking in lsp.lua
phase: 2
priority: high
dependencies: 08
---
## Description
Add cursor tracking via CursorMoved autocmd with debounce.
## Acceptance Criteria
- M.track_cursor() is CursorMoved callback
- Uses vim.defer_fn with 150ms debounce
- Calls resolve_symbol after debounce
- Fires M.on_symbol_changed callback
- Does not fire if cursor on same symbol
