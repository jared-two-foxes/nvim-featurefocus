-- lua/featurefocus/init.lua
-- Main entry point for nvim-featurefocus
-- Loads submodules and provides setup() function

local M = {}

-- Version detection (set early for downstream use)
M.is_nvim_010 = vim.fn.has("nvim-0.10") == 1
M.is_nvim_09 = vim.fn.has("nvim-0.9") == 1

--- Safely require a submodule, returning nil on failure.
---@param name string module name (e.g. "featurefocus.config")
---@return table|nil
local function _safe_require(name)
  local ok, mod = pcall(require, name)
  if not ok then
    vim.notify(string.format("nvim-featurefocus: could not load %s -- %s", name, mod), vim.log.levels.WARN)
    return nil
  end
  return mod
end

-- Load all submodules
local config_mod    = _safe_require("featurefocus.config")
local types_mod     = _safe_require("featurefocus.types")
local highlights_mod = _safe_require("featurefocus.highlights")
local lsp_mod       = _safe_require("featurefocus.lsp")
local decoration_mod = _safe_require("featurefocus.decoration")
local folding_mod   = _safe_require("featurefocus.folding")
local session_mod   = _safe_require("featurefocus.session")
local export_mod    = _safe_require("featurefocus.export")
local ui_mod        = _safe_require("featurefocus.ui")
local neo_tree_mod  = _safe_require("featurefocus.neo-tree")

M.modules = {
  config     = config_mod,
  types      = types_mod,
  highlights = highlights_mod,
  lsp        = lsp_mod,
  decoration = decoration_mod,
  folding    = folding_mod,
  session    = session_mod,
  export     = export_mod,
  ui         = ui_mod,
  neo_tree   = neo_tree_mod,
}

--- Setup function --- called once after deferred load.
--- Delegates to config_mod.setup() which owns defaults and validation,
--- then initialises every loaded submodule with the resolved config.
---@param opts table|nil User override configuration
function M.setup(opts)
  opts = opts or {}

  -- Initialise config first (it owns defaults + validation)
  if config_mod and config_mod.setup then
    config_mod.setup(opts)
  end

  M.config = config_mod and config_mod.get and config_mod.get() or {}

  -- Initialise each remaining loaded submodule
  for name, mod in pairs(M.modules) do
    if name ~= "config" and mod and mod.setup then
      local ok, err = pcall(mod.setup, M.config)
      if not ok then
        vim.notify(
          string.format("nvim-featurefocus: %s.setup failed -- %s", name, err),
          vim.log.levels.WARN
        )
      end
    end
  end
end

return M
