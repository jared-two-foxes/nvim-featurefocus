-- lua/featurefocus/decoration.lua
-- Dim/extmark engine for unfocused code regions
-- Uses nvim_buf_set_extmark with FeatureFocusDim highlight group.
-- Lines are dimmed row-by-row; focused symbol, references, and callers are spared.
-- Virtual text labels and sign-column markers provide quick visual scanning.

local M = {}

--- Namespace for dim extmarks
M.ns_id = vim.api.nvim_create_namespace("featurefocus_dim")

--- Namespace for virtual text labels (separate from dimming)
local VIRT_NS = vim.api.nvim_create_namespace("featurefocus_virt")

--- Sign group used to batch-unplace all featurefocus signs
local SIGN_GROUP = "FeatureFocus"

-- Define sign-column markers once at module load
pcall(vim.fn.sign_define, "FeatureFocusFocus", {
  text = ">>",
  texthl = "FeatureFocusCurrentSymbol",
  numhl = "FeatureFocusCurrentSymbol",
})
pcall(vim.fn.sign_define, "FeatureFocusRef", {
  text = "->",
  texthl = "FeatureFocusCaller",
  numhl = "FeatureFocusCaller",
})
pcall(vim.fn.sign_define, "FeatureFocusCaller", {
  text = "=>",
  texthl = "FeatureFocusCaller",
  numhl = "FeatureFocusCaller",
})

function M.setup(_opts)
  -- All visual assets defined at module load
end

--- Remove all dim extmarks, virtual text, and sign markers for a buffer.
---@param bufnr integer
function M.clear_focus(bufnr)
  pcall(vim.api.nvim_buf_clear_namespace, bufnr, M.ns_id, 0, -1)
  pcall(vim.api.nvim_buf_clear_namespace, bufnr, VIRT_NS, 0, -1)
  pcall(vim.fn.sign_unplace, SIGN_GROUP, { buffer = bufnr })
end

--- Place a virtual-text label at a specific line.
--- Tries overlay first (0.10+); falls back to eol for 0.9 compatibility.
---@param bufnr integer
---@param line integer 1-indexed line number
---@param text string Label text
---@param hl_group string Highlight group name
local function _place_virt(bufnr, line, text, hl_group)
  local ok = pcall(vim.api.nvim_buf_set_extmark, bufnr, VIRT_NS, line - 1, 0, {
    virt_text = { { text, hl_group } },
    virt_text_pos = "overlay",
    priority = 50,
  })
  if not ok then
    pcall(vim.api.nvim_buf_set_extmark, bufnr, VIRT_NS, line - 1, 0, {
      virt_text = { { text, hl_group } },
      virt_text_pos = "eol",
      priority = 50,
    })
  end
end

--- Place a sign marker at a specific line.
---@param bufnr integer
---@param line integer 1-indexed line
---@param sign_name string Defined sign name (e.g. "FeatureFocusRef")
local function _place_sign(bufnr, line, sign_name)
  pcall(vim.fn.sign_place, 0, SIGN_GROUP, sign_name, bufnr, {
    lnum = line,
    priority = 20,
  })
end

--- Apply dim extmarks, virtual-text labels, and sign markers.
--- Dims every line NOT in the keep-visible set.
--- Virtual-text labels and sign markers mark caller, reference, and focus lines.
---
---@param bufnr integer Buffer handle
---@param focus_data table { focused: SymbolInfo, references: FocusRange[], callers: FocusRange[] }
function M.apply_focus(bufnr, focus_data)
  M.clear_focus(bufnr)

  if not focus_data then
    return
  end

  -- Get the file path of the current buffer for cross-buffer matching
  local current_file = vim.api.nvim_buf_get_name(bufnr)

  -- Build keep-visible set
  local keep = {}  ---@type table<integer, true>

  -- Keep the focused symbol's definition range only if this is its definition file
  if focus_data.focused and focus_data.focused.lnum then
    local is_def_file = current_file and focus_data.focused.filename == current_file
    if is_def_file then
      keep[focus_data.focused.lnum] = true
      if focus_data.focused.range and focus_data.focused.range["end"] then
        for ln = focus_data.focused.lnum, focus_data.focused.range["end"][1] do
          keep[ln] = true
        end
      end
      _place_sign(bufnr, focus_data.focused.lnum, "FeatureFocusFocus")
    end
  end

  -- Keep reference lines that are in this buffer
  for _, ref in ipairs(focus_data.references or {}) do
    if current_file and ref.filename == current_file then
      for ln = ref.lnum_start, ref.lnum_end do
        keep[ln] = true
      end
    end
  end

  -- Keep caller lines that are in this buffer
  for _, caller in ipairs(focus_data.callers or {}) do
    if current_file and caller.filename == current_file then
      for ln = caller.lnum_start, caller.lnum_end do
        keep[ln] = true
      end
    end
  end

  -- If there are no keep lines for this buffer, don't dim anything
  -- (this buffer has no relation to the focused symbol)
  if vim.tbl_isempty(keep) then
    return
  end

  -- Dim all other lines
  local ok, line_count = pcall(vim.api.nvim_buf_line_count, bufnr)
  if not ok or type(line_count) ~= "number" then
    return
  end

  for ln = 1, line_count do
    if not keep[ln] then
      pcall(vim.api.nvim_buf_set_extmark, bufnr, M.ns_id, ln - 1, 0, {
        end_line = ln,
        end_col = 0,
        hl_group = "FeatureFocusDim",
        hl_eol = true,
        priority = 10000,
      })
    end
  end
end

return M
