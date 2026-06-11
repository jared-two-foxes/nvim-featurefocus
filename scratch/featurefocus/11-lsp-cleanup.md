---
task_id: 11
title: LSP cleanup on buffer close
phase: 2
priority: high
dependencies: 08,09,10
---
## Description
Add cleanup on BufDelete/BufWipeout to remove autocmds and caches.
## Acceptance Criteria
- M.cleanup_buffer(bufnr) clears all cached data
- Autocmd on BufWipeout triggers cleanup
- Double-cleanup is no-op
