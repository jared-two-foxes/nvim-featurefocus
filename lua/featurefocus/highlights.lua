-- lua/featurefocus/highlights.lua
-- Highlight group definitions for nvim-featurefocus
-- Re-applied on ColorScheme event; cterm fallbacks for no-truecolor terminals

local M = {}

local bit = require("bit")
local augroup = vim.api.nvim_create_augroup("FeatureFocusHighlights", { clear = true })

--- Blend two RGB colours by a factor.
---@param fg integer Foreground colour (0xRRGGBB)
---@param bg integer Background colour (0xRRGGBB)
---@param factor number Blend factor 0.0–1.0 (1 = full fg, 0 = full bg)
---@return integer
local function _blend(fg, bg, factor)
  local inv = 1.0 - factor
  local r = (bit.band(bit.rshift(fg, 16), 0xFF)) * factor + (bit.band(bit.rshift(bg, 16), 0xFF)) * inv
  local g = (bit.band(bit.rshift(fg, 8),  0xFF)) * factor + (bit.band(bit.rshift(bg, 8),  0xFF)) * inv
  local b = (bit.band(fg,        0xFF)) * factor + (bit.band(bg,        0xFF)) * inv
  return bit.bor(bit.lshift(math.floor(r), 16), bit.lshift(math.floor(g), 8), math.floor(b))
end

--- (Re-)create all featurefocus highlight groups.
--- Called at setup and on every ColorScheme event.
---@param config table FeatureFocusConfig (validated)
function M.setup_highlights(config)
  local ok, normal = pcall(vim.api.nvim_get_hl, 0, { name = "Normal" })
  if not ok or type(normal) ~= "table" then
    normal = { fg = 0xCCCCCC, bg = 0x000000 }
  end

  -- 1. FeatureFocusDim — dimmed text color, normal background
  local dim_factor = config.dim_opacity or 0.3
  local dim_fg = _blend(normal.fg or 0xCCCCCC, normal.bg or 0x000000, dim_factor)

  vim.api.nvim_set_hl(0, "FeatureFocusDim", {
    fg = dim_fg,
    bg = normal.bg or 0x000000,
    ctermfg = "DarkGray",
    default = true,
  })

  -- 2. FeatureFocusCurrentSymbol — links to Special (visible highlight)
  vim.api.nvim_set_hl(0, "FeatureFocusCurrentSymbol", {
    link = "Special",
    default = true,
  })

  -- 3. FeatureFocusCaller — links to Underlined (call sites)
  vim.api.nvim_set_hl(0, "FeatureFocusCaller", {
    link = "Underlined",
    default = true,
  })
end

--- Setup function — registers highlights and ColorScheme listener.
---@param config table FeatureFocusConfig
function M.setup(config)
  M.setup_highlights(config)

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = augroup,
    callback = function()
      M.setup_highlights(config)
    end,
  })
end

return M
