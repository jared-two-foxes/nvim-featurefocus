---
task_id: 25
title: JSON format export
phase: 6
priority: medium
dependencies: 23
---
## Description
JSON format export for programmatic consumption.
## Acceptance Criteria
- export_json returns table with file/active_symbol/history/surroundings
- export_clipboard_json serializes via vim.fn.json_encode
- Handles special characters
