---
task_id: 26
title: Export metadata type definitions
phase: 6
priority: low
dependencies: 23,25
---
## Description
Define ExportData class and ExportFormat type in types.lua.
## Acceptance Criteria
- ---@class ExportData with fields
- ExportFormat: markdown|json|clipboard
- Type annotations on export.lua public functions
