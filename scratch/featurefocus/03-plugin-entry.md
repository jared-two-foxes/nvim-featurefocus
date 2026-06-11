---
task_id: 03
title: Implement plugin/featurefocus.lua entry point
phase: 0
priority: highest
dependencies: 01
---
## Description
Create plugin/featurefocus.lua with deferred loading via nvim_create_autocmd.
## Acceptance Criteria
- Uses vim.api.nvim_create_autocmd for deferred loading
- Sets vim.g.featurefocus_default_keymaps = false by default
- Gracefully handles missing module (pcall)
- Sets up :FeatureFocus command via nvim_create_user_command
