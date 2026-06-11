---
task_id: 30
title: Export commands
phase: 7
priority: medium
dependencies: 23,24,25,27
---
## Description
:FeatureFocusExport, :FeatureFocusExportClipboard, :FeatureFocusExportJSON.
## Acceptance Criteria
- Opens scratch buffer or copies to clipboard
- Named [featurefocus-export], filetype=markdown or json
- Notify on success/failure, no-active-session
- Reuses existing export buffer if open
