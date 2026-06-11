---
task_id: 22
title: Multi-window state management
phase: 5
priority: medium
dependencies: 19
---
## Description
Each window maintains independent focus state. State keyed by (winid,bufnr).
## Acceptance Criteria
- WinEnter restores window focus, WinLeave saves it
- Dimming independent per window
- State cleaned on WinClosed
- Quickfix/location windows ignored
