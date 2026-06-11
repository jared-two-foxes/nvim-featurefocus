---
task_id: 05
title: Define type annotations in Lua
phase: 1
priority: high
dependencies: 04
---
## Description
Define core type annotations using LuaLS ---@class, ---@field in types.lua.
## Acceptance Criteria
- Types: FeatureFocusConfig, SymbolInfo, SessionInfo, ExportFormat
- Uses ---@class and ---@field annotations throughout
- No runtime code beyond returning empty table
- Compatible with Lua 5.1 (LuaJIT) and Neovim 0.9+
