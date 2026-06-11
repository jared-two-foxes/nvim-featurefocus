-- lua/featurefocus/folding.lua
-- Fold non-focused regions via foldmethod=expr and foldexpr string expressions
-- with v:lua callbacks. Saves and restores the previous foldmethod / foldexpr / foldtext.

local M = {}

-- Saved window-local fold settings for restoration
local _saved = {}  ---@type table<integer, { foldmethod: string, foldexpr: string|function, foldtext: string|function }>

-- Current fold mode: "" (inactive), "all", "callers"
local _mode = ""

-- Keep sets indexed by window id (used by _compute_fold v:lua callback)
local _keep_by_winid = {}  ---@type table<integer, table<integer, true>>

function M.setup(_opts)
  _saved = {}
  _mode = ""
  _keep_by_winid = {}
end

--- Save the current fold settings for a window.
---@param winid integer Window id
local function _save(winid)
  _saved[winid] = {
    foldmethod = vim.wo[winid].foldmethod,
    foldexpr = vim.wo[winid].foldexpr,
    foldtext = vim.wo[winid].foldtext,
  }
end

--- Restore previously saved fold settings for a window.
---@param winid integer Window id
local function _restore(winid)
  local saved = _saved[winid]
  if not saved then return end
  _keep_by_winid[winid] = nil
  pcall(function()
    vim.wo[winid].foldmethod = saved.foldmethod
    vim.wo[winid].foldexpr = saved.foldexpr
    vim.wo[winid].foldtext = saved.foldtext
  end)
  _saved[winid] = nil
end

--- Called via v:lua from the foldexpr string expression.
--- Returns the fold level for the line at vim.v.lnum.
function M._compute_fold()
  local lnum = vim.v.lnum
  local winid = vim.api.nvim_get_current_win()
  local keep = _keep_by_winid[winid]
  if not keep then return "=" end
  if keep[lnum] then return "0" end
  if lnum == 1 or keep[lnum - 1] then return ">1" end
  return "="
end

--- Build the keep-visible set for "all" mode (focused symbol body only).
local function _build_keep_all(focus_data)
  local keep = {}
  if focus_data.focused and focus_data.focused.lnum then
    keep[focus_data.focused.lnum] = true
    if focus_data.focused.range and focus_data.focused.range["end"] then
      for ln = focus_data.focused.lnum, focus_data.focused.range["end"][1] do
        keep[ln] = true
      end
    end
  end
  return keep
end

--- Build the keep-visible set for "callers" mode (focused symbol body only).
local function _build_keep_callers(focus_data)
  local keep = {}
  if focus_data.focused and focus_data.focused.lnum then
    keep[focus_data.focused.lnum] = true
    if focus_data.focused.range and focus_data.focused.range["end"] then
      for ln = focus_data.focused.lnum, focus_data.focused.range["end"][1] do
        keep[ln] = true
      end
    end
  end
  return keep
end

--- Apply folding with a given keep set by setting string expressions with v:lua.
---@param winid integer
---@param keep table<integer, true>
local function _apply(winid, keep)
  _keep_by_winid[winid] = keep
  vim.wo[winid].foldmethod = "expr"
  vim.wo[winid].foldexpr = 'v:lua.require("featurefocus.folding")._compute_fold()'
  vim.cmd("normal! zx")
end

--- Fold all non-focused lines (focused + refs + callers kept visible).
---@param bufnr integer
---@param focus_data table
function M.fold_non_focused(bufnr, focus_data)
  local wins = vim.fn.win_findbuf(bufnr)
  if #wins == 0 then return end
  local winid = wins[1]

  _save(winid)
  _mode = "all"

  _apply(winid, _build_keep_all(focus_data))
end

--- Fold only caller regions (focused + refs kept visible, callers folded).
---@param bufnr integer
---@param focus_data table
---@return string The current fold mode ("callers")
function M.fold_callers_only(bufnr, focus_data)
  local wins = vim.fn.win_findbuf(bufnr)
  if #wins == 0 then return "" end
  local winid = wins[1]

  _save(winid)
  _mode = "callers"

  _apply(winid, _build_keep_callers(focus_data))
  return _mode
end

--- Restore original fold settings for all tracked windows, regardless of mode.
function M.unfold_all()
  for winid, _ in pairs(_saved) do
    _restore(winid)
  end
  _mode = ""
end

--- Alias for unfold_all() — clears all folds and decorations.
M.clear_folds = M.unfold_all

--- Return the current fold mode string: "", "all", or "callers".
---@return string
function M.get_fold_mode()
  return _mode
end

--- Alias for fold_non_focused — apply folding to non-focused regions.
M.apply_folds = M.fold_non_focused

--- Alias for fold_callers_only — fold to show only callers.
M.fold_callers = M.fold_callers_only

--- Toggle folding on/off.
---@param bufnr integer
---@param focus_data table
---@return boolean True if folding is now active, false if inactive
function M.toggle_folds(bufnr, focus_data)
  if _mode ~= "" then
    M.unfold_all()
    return false
  else
    local wins = vim.fn.win_findbuf(bufnr)
    if #wins == 0 then return false end
    local winid = wins[1]
    _save(winid)
    _mode = "all"
    _apply(winid, _build_keep_all(focus_data))
    return true
  end
end

return M
