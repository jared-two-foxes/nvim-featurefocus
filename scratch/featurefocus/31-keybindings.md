---
task_id: 31
title: Keybinding integration
phase: 7
priority: medium
dependencies: 27
---
## Description
Default keybindings via vim.keymap.set. Controlled by vim.g.featurefocus_default_keymaps.
## Acceptance Criteria
- leader ff/fC/ft/fn/fp/fb/fF/fz/fu mappings
- Buffer-local maps
- desc strings for which-key
- clear_keymaps removes all, set_keymaps applies
- Skips conflicting mappings with warning
