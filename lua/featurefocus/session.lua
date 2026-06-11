-- lua/featurefocus/session.lua
-- Session lifecycle, multi-window state, symbol history, auto-focus

local M = {}

-- Sessions keyed by "winid:bufnr" compound key
local _sessions = {}  ---@type table<string, table>

-- Reference cache: maps "bufnr:name" -> result; max 20 LRU
local _ref_cache = {}       ---@type table<string, table>
local _ref_cache_keys = {}  ---@type string[]
local CACHE_MAX = 20

-- Track cleaned buffers for no-op double cleanup
local _cleaned_buffers = {}  ---@type table<integer, true>

-- Symbol navigation history (circular buffer)
local _history = {}    ---@type SymbolInfo[]
local _hpos = 0
local _hmax = 50

-- Auto-focus state, keyed by window id
local _auto_focus = {}  ---@type table<integer, boolean>

-- CursorMoved autocmd id (for enable/disable of auto-focus)
local _cursor_auto_id = nil

local augroup = vim.api.nvim_create_augroup("FeatureFocusSession", { clear = true })

-- Quickfix / location-list window types to ignore
local IGNORE_BTYPES = { quickfix = true, locationlist = true }

local function _is_ignored(winid)
  local bufnr = vim.api.nvim_win_get_buf(winid)
  return IGNORE_BTYPES[vim.bo[bufnr].buftype]
end

local function _key(winid, bufnr)
  return string.format("%d:%d", winid, bufnr)
end

--- Find the most recent session in a window that has focus_data.
---@param winid integer
---@return table|nil
local function _find_window_session(winid)
  local best, best_time = nil, 0
  for k, s in pairs(_sessions) do
    if s.focus_data and k:find(string.format("^%d:", winid)) then
      local t = s.updated_at or 0
      if t > best_time then
        best = s
        best_time = t
      end
    end
  end
  return best
end

function M.setup(opts)
  opts = opts or {}
  _sessions = {}
  _ref_cache = {}
  _ref_cache_keys = {}
  _cleaned_buffers = {}
  _history = {}
  _hpos = 0
  _hmax = opts.max_session_history or 50
  _auto_focus = {}
  _cursor_auto_id = nil

  vim.api.nvim_create_autocmd("TextChanged", {
    group = augroup,
    callback = function() M.invalidate_cache() end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = augroup,
    callback = function(args) M.cleanup_buffer(args.buf) end,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = augroup,
    callback = function(args)
      local winid = tonumber(args.match)
      if winid then
        for k, _ in pairs(_sessions) do
          if k:find(string.format("^%d:", winid)) then
            _sessions[k] = nil
          end
        end
        _auto_focus[winid] = nil
      end
    end,
  })
  vim.api.nvim_create_autocmd("WinLeave", {
    group = augroup,
    callback = function(args)
      if IGNORE_BTYPES[vim.bo[args.buf].buftype] then return end
      local winid = tonumber(args.match) or vim.api.nvim_get_current_win()
      local bufnr = args.buf or vim.api.nvim_win_get_buf(winid)
      local deco = require("featurefocus.decoration")
      deco.clear_focus(bufnr)
    end,
  })
  vim.api.nvim_create_autocmd("WinEnter", {
    group = augroup,
    callback = function(args)
      if IGNORE_BTYPES[vim.bo[args.buf].buftype] then return end
      local winid = vim.api.nvim_get_current_win()
      -- Try per-buffer session first, then fall back to any window session
      local session = _sessions[_key(winid, args.buf)]
      if not (session and session.focus_data) then
        session = _find_window_session(winid)
      end
      if session and session.focus_data then
        local deco = require("featurefocus.decoration")
        deco.apply_focus(args.buf, session.focus_data)
      end
    end,
  })
end

--------------------------------------------------------------------
-- Session lifecycle (per window-buffer pair)
--------------------------------------------------------------------

---@param winid integer|nil current window
---@param bufnr integer
---@return table
function M.start_session(winid, bufnr)
  winid = winid or vim.api.nvim_get_current_win()
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if _is_ignored(winid) then return nil end

  local k = _key(winid, bufnr)
  if _sessions[k] then
    _sessions[k].updated_at = os.time()
    return _sessions[k]
  end
  local session = {
    symbol = nil, mode = "dim", locations = {},
    created_at = os.time(), updated_at = os.time(),
    source = "cursor", bufnr = bufnr, winid = winid, focus_data = nil,
  }
  _sessions[k] = session
  M.active_session = session
  return session
end

---@param winid integer|nil
---@param bufnr integer|nil
---@return table|nil
function M.stop_session(winid, bufnr)
  winid = winid or vim.api.nvim_get_current_win()
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local k = _key(winid, bufnr)
  local session = _sessions[k]
  if not session then return nil end
  session.updated_at = os.time()
  if M.active_session == session then M.active_session = nil end
  return session
end

---@param winid integer|nil
---@param bufnr integer|nil
---@return table|nil
function M.get_session(winid, bufnr)
  winid = winid or vim.api.nvim_get_current_win()
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  return _sessions[_key(winid, bufnr)]
end

--------------------------------------------------------------------
-- Symbol history navigation
--------------------------------------------------------------------

---@param symbol table
function M.record_symbol(symbol)
  if not symbol or not symbol.name then return end
  if _hpos > 0 and _history[_hpos] and _history[_hpos].name == symbol.name
    and _history[_hpos].filename == symbol.filename then
    _history[_hpos] = symbol
    return
  end
  for i = _hpos + 1, #_history do _history[i] = nil end
  _hpos = _hpos + 1
  _history[_hpos] = symbol
  if #_history > _hmax then
    table.remove(_history, 1)
    _hpos = _hpos - 1
  end
end

---@return table|nil
function M.back()
  if _hpos <= 1 then return nil end
  _hpos = _hpos - 1
  return _history[_hpos]
end

---@return table|nil
function M.forward()
  if _hpos >= #_history then return nil end
  _hpos = _hpos + 1
  return _history[_hpos]
end

---@return table|nil
function M.current()
  return _history[_hpos]
end

---@param count integer|nil number of recent entries (default: all)
---@return table[]
function M.recent_history(count)
  count = count or #_history
  if #_history == 0 then return {} end
  local start = math.max(1, _hpos - count + 1)
  if start > #_history then start = 1 end
  local result = {}
  for i = start, _hpos do
    table.insert(result, _history[i])
  end
  return result
end

--------------------------------------------------------------------
-- Auto-focus mode (per-window)
--------------------------------------------------------------------

function M.enable_auto_focus()
  local winid = vim.api.nvim_get_current_win()
  _auto_focus[winid] = true
  if not _cursor_auto_id then
    _cursor_auto_id = vim.api.nvim_create_autocmd("CursorMoved", {
      group = augroup,
      callback = function()
        local w = vim.api.nvim_get_current_win()
        if not _auto_focus[w] then return end
        local bufnr = vim.api.nvim_get_current_buf()
        local cursor = vim.api.nvim_win_get_cursor(w)
        local lsp_mod = require("featurefocus.lsp")
        local symbol = lsp_mod.resolve_symbol(bufnr, cursor[1] - 1, cursor[2])
        if symbol then M.focus_symbol(bufnr, symbol) end
      end,
    })
  end
  local bufnr = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local lsp_mod = require("featurefocus.lsp")
  local symbol = lsp_mod.resolve_symbol(bufnr, cursor[1] - 1, cursor[2])
  if symbol then M.focus_symbol(bufnr, symbol) end
end

function M.disable_auto_focus()
  _auto_focus[vim.api.nvim_get_current_win()] = nil
end

---@return boolean
function M.toggle_auto_focus()
  local winid = vim.api.nvim_get_current_win()
  if _auto_focus[winid] then
    M.disable_auto_focus()
    return false
  else
    M.enable_auto_focus()
    return true
  end
end

--------------------------------------------------------------------
-- Statusline
--------------------------------------------------------------------

---@return string
function M.statusline_data()
  local winid = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()
  local session = _sessions[_key(winid, bufnr)]
  if not session or not session.focus_data then return "" end
  local data = session.focus_data
  local name = data.focused and data.focused.name or "?"
  local ref_count = #(data.references or {})
  local caller_count = #(data.callers or {})
  return string.format("  %s (refs:%d, callers:%d)", name, ref_count, caller_count)
end

--------------------------------------------------------------------
-- Cache management
--------------------------------------------------------------------

---@param bufnr integer|nil
function M.invalidate_cache(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local prefix = tostring(bufnr) .. ":"
  local remaining_keys = {}
  local remaining_cache = {}
  for _, key in ipairs(_ref_cache_keys) do
    if not key:find(prefix, 1, true) then
      remaining_cache[key] = _ref_cache[key]
      table.insert(remaining_keys, key)
    end
  end
  _ref_cache = remaining_cache
  _ref_cache_keys = remaining_keys
end

---@param bufnr integer
function M.cleanup_buffer(bufnr)
  if _cleaned_buffers[bufnr] then return end
  _cleaned_buffers[bufnr] = true
  M.invalidate_cache(bufnr)
  for k, session in pairs(_sessions) do
    if session.bufnr == bufnr then
      _sessions[k] = nil
    end
  end
  if M.active_session and M.active_session.bufnr == bufnr then
    M.active_session = nil
  end
end

local function _evict_one()
  if #_ref_cache_keys == 0 then return end
  local oldest = _ref_cache_keys[1]
  _ref_cache[oldest] = nil
  table.remove(_ref_cache_keys, 1)
end

local function _touch(key)
  for i, k in ipairs(_ref_cache_keys) do
    if k == key then
      table.remove(_ref_cache_keys, i)
      break
    end
  end
  table.insert(_ref_cache_keys, key)
end

---@param bufnr integer
---@param symbol table
---@return table
function M.focus_symbol(bufnr, symbol)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if not symbol or not symbol.name then
    return { focused = symbol, references = {}, callers = {} }
  end
  M.record_symbol(symbol)

  local key = string.format("%d:%s", bufnr, symbol.name)
  local cached = _ref_cache[key]
  if cached then
    _touch(key)
    local lsp_mod = require("featurefocus.lsp")
    local callers = lsp_mod.get_callers(bufnr, symbol.lnum - 1, symbol.col, symbol.range)
    return { focused = symbol, references = cached.references, callers = callers }
  end

  if #_ref_cache_keys >= CACHE_MAX then _evict_one() end
  local lsp_mod = require("featurefocus.lsp")
  local references = lsp_mod.get_references(bufnr, symbol.lnum - 1, symbol.col)
  local sr = symbol.range or {
    start = { symbol.lnum, symbol.col },
    ["end"] = { symbol.lnum + 5, symbol.col + 20 },
  }
  local callers = lsp_mod.get_callers(bufnr, symbol.lnum - 1, symbol.col, sr)
  local result = { focused = symbol, references = references, callers = callers }
  _ref_cache[key] = result
  table.insert(_ref_cache_keys, key)
  return result
end

return M
