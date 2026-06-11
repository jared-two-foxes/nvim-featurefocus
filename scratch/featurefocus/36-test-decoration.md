---
task_id: 36
title: Tests for decoration.lua
phase: 9
priority: high
dependencies: 13,14,15
---
## Description
Unit tests using scratch buffer with known content.
## Acceptance Criteria
- apply_focus creates correct extmarks
- clear_focus removes all
- Multiple apply->clear cycles
- Empty buffer, namespace isolation
