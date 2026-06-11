---
task_id: 04
title: Scaffold Lua module directory with init.lua
phase: 0
priority: highest
dependencies: 01,03
---
## Description
Create lua/featurefocus/init.lua as module entry. Create submodule stubs.
## Acceptance Criteria
- Requires submodules via require("featurefocus.X") for each stub
- Exposes setup(opts) function
- Handles missing submodules gracefully
- Each stub contains minimal M.setup = function(opts) end
