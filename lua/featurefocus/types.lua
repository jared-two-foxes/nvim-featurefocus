-- lua/featurefocus/types.lua
-- Type annotations and shared type definitions
-- Uses LuaLS ---@class / ---@field annotations.
-- Compatible with Lua 5.1 (LuaJIT) and Neovim 0.9+.

local M = {}

---@class FeatureFocusConfig
---@field dim_opacity number            Opacity for dimmed code (0.0–1.0)
---@field highlight_group string       Highlight group for dim extmarks
---@field fold_method string           Folding method: "expr" | "marker" | "manual"
---@field auto_focus boolean           Automatically focus on cursor symbol
---@field max_session_history number   Max remembered sessions
---@field auto_fold boolean            Auto-fold non-focused regions on activation
---@field include_references boolean   Include call sites across workspace
---@field include_callee_defs boolean  Include definitions of called functions
---@field max_reference_files number   Cap on files scanned for references
---@field show_focus_border boolean    Left border accent on focused regions
---@field export_format string         Output format: "markdown" | "json" | "plain" | "xml"
---@field exclude_patterns string[]    Glob patterns excluded from reference scanning
---@field default_keymaps boolean      Register default keybindings

---@class SymbolInfo
---@field name       string   Symbol name (e.g. function/class name)
---@field kind       integer  LSP SymbolKind (1=File, 2=Module, 3=Namespace, ...)
---@field filename   string   Absolute path to the source file
---@field lnum       integer  1-indexed start line
---@field col        integer  0-indexed start column
---@field uri        string   LSP document URI
---@field detail     string|nil LSP detail string (signature / type info)
---@field range      table|nil  LSP range: { start = { lnum, col }, ["end"] = { lnum, col } }

---@class FocusRange
---@field filename  string   File path
---@field lnum_start integer 1-indexed start line
---@field lnum_end   integer 1-indexed end line
---@field col_start  integer 0-indexed start column
---@field col_end    integer 0-indexed end column

---@class SessionInfo
---@field symbol     SymbolInfo                The focused symbol
---@field mode       "dim"|"fold"              Current display mode
---@field locations  table<string, FocusRange[]> Map of filename to focused ranges
---@field created_at number                    os.time() of session start
---@field updated_at number                    os.time() of last update
---@field source     "cursor"|"selection"|"manual" How focus was activated

---@alias ExportFormat "'markdown'"|"'json'"|"'plain'"|"'xml'"|"'clipboard'"

---@class ExportData
---@field file           string                                Relative file path
---@field active_symbol  { name: string, kind: string|nil, detail: string|nil, line: integer|nil }
---@field callers        { name: string, file: string|nil, line: integer|nil }[]
---@field references     { file: string|nil, line: integer|nil }[]
---@field history        { name: string, file: string|nil }[]
---@field surroundings   { line: integer, text: string, cursor: boolean }[]

--- Focus activation source
M.FocusSource = { CURSOR = "cursor", SELECTION = "selection", MANUAL = "manual" }

--- Display mode
M.DisplayMode = { DIM = "dim", FOLD = "fold" }

function M.setup(_opts)
  -- Pure annotations module — no runtime setup needed
end

return M
