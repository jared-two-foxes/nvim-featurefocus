-- lua/featurefocus/config.lua
-- User configuration — defaults, deep-merge, validation

local M = {}

local default_config = {
  dim_opacity = 0.3,
  highlight_group = "FeatureFocusDim",
  fold_method = "expr",
  auto_focus = true,
  max_session_history = 50,
  auto_fold = false,
  include_references = true,
  include_callee_defs = false,
  max_reference_files = 20,
  show_focus_border = true,
  export_format = "markdown",
  exclude_patterns = { "node_modules/*", ".git/*" },
  default_keymaps = true,
  neo_tree = { enabled = true },
}

M.config = {}

--- Deep-merge user opts with defaults and store in M.config.
---@param opts table|nil User override configuration
function M.setup(opts)
  opts = opts or {}
  M.config = vim.tbl_deep_extend("keep", opts, default_config)
end

--- Return a validated shallow copy of the current config.
--- Validates dim_opacity [0,1] and max_session_history positive int.
---@return table
function M.get()
  local cfg = vim.deepcopy(M.config)

  -- dim_opacity must be in [0, 1]
  if type(cfg.dim_opacity) ~= "number" or cfg.dim_opacity < 0 or cfg.dim_opacity > 1 then
    cfg.dim_opacity = default_config.dim_opacity
  end

  -- max_session_history must be a positive integer
  if type(cfg.max_session_history) ~= "number"
    or cfg.max_session_history < 1
    or cfg.max_session_history ~= math.floor(cfg.max_session_history)
  then
    cfg.max_session_history = default_config.max_session_history
  end

  return cfg
end

return M
