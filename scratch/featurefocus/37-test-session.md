---
task_id: 37
title: Tests for session.lua
phase: 9
priority: high
dependencies: 19,20,21
---
## Description
Unit tests for session lifecycle, history, and auto-focus.
## Acceptance Criteria
- start/stop session, duplicate no-op
- back/forward navigation
- Consecutive dupes deduplicated
- Circular buffer max size
- Auto-focus toggle per-window
