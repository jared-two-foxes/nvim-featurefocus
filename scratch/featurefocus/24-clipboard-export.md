---
task_id: 24
title: Clipboard export integration
phase: 6
priority: medium
dependencies: 23
---
## Description
Copy exported markdown to system clipboard via setreg(+).
## Acceptance Criteria
- copy_to_clipboard generates markdown and copies
- Shows vim.notify with char count
- Falls back if clipboard unavailable
- export_and_open opens in scratch buffer
