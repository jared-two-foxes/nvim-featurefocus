---
task_id: 01
title: Scaffold Neovim plugin directory structure
phase: 0
priority: highest
dependencies: none
---
## Description
Create standard Neovim plugin directory layout for nvim-featurefocus.
Directories: lua/featurefocus/, plugin/, doc/, scratch/featurefocus/.
## Acceptance Criteria
- All directories exist
- Plugin script uses nvim_create_autocmd for deferred loading
- Handles both Neovim 0.9 and 0.10 differences
