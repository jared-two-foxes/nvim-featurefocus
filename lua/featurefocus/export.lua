-- lua/featurefocus/export.lua
-- AI context export — markdown, json, clipboard, scratch buffer
-- All public functions annotated with types from types.lua.

local M = {}

function M.setup(_opts)
end

--------------------------------------------------------------------
-- Markdown Export (Task 23)
--------------------------------------------------------------------

---Generate a structured Markdown document of the current focus session.
---Returns nil when no session is active.
---@return string|nil
function M.export_markdown()
  local winid = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()
  local sess_mod = require("featurefocus.session")
  local session = sess_mod.get_session(winid, bufnr)
  if not session or not session.focus_data then return nil end

  local data = session.focus_data
  local focused = data.focused
  if not focused then return nil end

  local lines = {}
  local function add(s) table.insert(lines, s) end

  -- Header
  add("# Feature Focus Report")
  add("")

  -- Active Symbol section
  add("## Active Symbol")
  add("")
  add(string.format("- **Name**: `%s`", focused.name or "?"))
  if focused.detail then add(string.format("- **Detail**: %s", focused.detail)) end
  if focused.kind then add(string.format("- **Kind**: %s", focused.kind)) end
  local filename = focused.filename or vim.api.nvim_buf_get_name(bufnr)
  add(string.format("- **File**: `%s`", vim.fn.fnamemodify(filename, ":.")))
  if focused.lnum then add(string.format("- **Line**: %d", focused.lnum)) end
  add("")

  -- Callers section
  local callers = data.callers or {}
  if #callers > 0 then
    add("## Callers")
    add("")
    for _, caller in ipairs(callers) do
      local cf = caller.filename or vim.api.nvim_buf_get_name(caller.bufnr or bufnr)
      add(string.format("- `%s` at `%s:%d`", caller.name or "?", vim.fn.fnamemodify(cf, ":."), caller.lnum or 0))
    end
    add("")
  end

  -- References section
  local references = data.references or {}
  if #references > 0 then
    add("## References")
    add("")
    for _, ref in ipairs(references) do
      local rf = ref.filename or vim.api.nvim_buf_get_name(ref.bufnr or bufnr)
      add(string.format("- `%s:%d`", vim.fn.fnamemodify(rf, ":."), ref.lnum or 0))
    end
    add("")
  end

  -- Recent History section
  local history = sess_mod.recent_history(5)
  if #history > 0 then
    add("## Recent Navigation History")
    add("")
    for _, entry in ipairs(history) do
      local ef = entry.filename or ""
      add(string.format("- `%s` in `%s`", entry.name or "?", vim.fn.fnamemodify(ef, ":.")))
    end
    add("")
  end

  -- Surrounding Code Context section
  add("## Surrounding Code Context")
  add("")
  add("```")
  local cursor = vim.api.nvim_win_get_cursor(0)
  local cur_line = cursor[1]
  local total_lines = vim.api.nvim_buf_line_count(bufnr)
  local start_line = math.max(1, cur_line - 10)
  local end_line = math.min(total_lines, cur_line + 5)

  for l = start_line, end_line do
    local text = vim.api.nvim_buf_get_lines(bufnr, l - 1, l, false)[1] or ""
    local prefix = (l == cur_line) and "> " or "  "
    add(string.format("%s%s", prefix, text))
  end
  add("```")
  add("")

  return table.concat(lines, "\n")
end

--------------------------------------------------------------------
-- Clipboard Export (Task 24)
--------------------------------------------------------------------

---Generate markdown and copy to system clipboard.
---Shows vim.notify with char count on success.
---Falls back gracefully if no clipboard tool is available.
---@return boolean true on success
function M.copy_to_clipboard()
  local ok, markdown = pcall(M.export_markdown)
  if not ok or not markdown then
    vim.notify("Feature Focus: No active session to export", vim.log.levels.WARN)
    return false
  end

  local has_clipboard = vim.fn.executable("win32yank") == 1
    or vim.fn.executable("pbcopy") == 1
    or vim.fn.executable("xclip") == 1
    or vim.fn.has("clipboard") == 1

  if not has_clipboard then
    vim.notify("Feature Focus: No clipboard tool found. Use export_and_open() instead.", vim.log.levels.WARN)
    return false
  end

  vim.fn.setreg("+", markdown)
  local char_count = #markdown
  vim.notify(string.format("Feature Focus: Copied %d characters to clipboard", char_count), vim.log.levels.INFO)
  return true
end

---Open the exported Markdown in a new scratch buffer.
---Buffer is nofile, bufhidden=wipe, filetype=markdown.
---@return boolean true on success
function M.export_and_open()
  local ok, markdown = pcall(M.export_markdown)
  if not ok or not markdown then
    vim.notify("Feature Focus: No active session to export", vim.log.levels.WARN)
    return false
  end

  vim.api.nvim_command("new")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "markdown"
  vim.api.nvim_buf_set_name(buf, "featurefocus-export.md")
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(markdown, "\n"))
  vim.api.nvim_buf_set_option(buf, "modified", false)
  vim.notify("Feature Focus: Export opened in scratch buffer", vim.log.levels.INFO)
  return true
end

--------------------------------------------------------------------
-- JSON Export (Task 25)
--------------------------------------------------------------------

---Return the current focus session as a structured Lua table.
---Fields: file, active_symbol, callers, references, history, surroundings.
---Returns nil when no session is active.
---@return ExportData|nil
function M.export_json()
  local winid = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()
  local sess_mod = require("featurefocus.session")
  local session = sess_mod.get_session(winid, bufnr)
  if not session or not session.focus_data then return nil end

  local data = session.focus_data
  local focused = data.focused
  if not focused then return nil end

  local result = {
    file = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":."),
    active_symbol = {
      name = focused.name,
      kind = focused.kind,
      detail = focused.detail,
      line = focused.lnum,
    },
    callers = {},
    references = {},
    history = {},
    surroundings = {},
  }

  for _, caller in ipairs(data.callers or {}) do
    table.insert(result.callers, {
      name = caller.name,
      file = caller.filename and vim.fn.fnamemodify(caller.filename, ":.") or nil,
      line = caller.lnum,
    })
  end

  for _, ref in ipairs(data.references or {}) do
    table.insert(result.references, {
      file = ref.filename and vim.fn.fnamemodify(ref.filename, ":.") or nil,
      line = ref.lnum,
    })
  end

  local history = sess_mod.recent_history(5)
  for _, entry in ipairs(history) do
    table.insert(result.history, {
      name = entry.name,
      file = entry.filename and vim.fn.fnamemodify(entry.filename, ":.") or nil,
    })
  end

  local cursor = vim.api.nvim_win_get_cursor(0)
  local cur_line = cursor[1]
  local total_lines = vim.api.nvim_buf_line_count(bufnr)
  local start_line = math.max(1, cur_line - 10)
  local end_line = math.min(total_lines, cur_line + 5)
  for l = start_line, end_line do
    local text = vim.api.nvim_buf_get_lines(bufnr, l - 1, l, false)[1] or ""
    table.insert(result.surroundings, {
      line = l,
      text = text,
      cursor = (l == cur_line),
    })
  end

  return result
end

---Serialize the current focus session to JSON and copy to system clipboard.
---@return boolean true on success
function M.export_clipboard_json()
  local ok, data = pcall(M.export_json)
  if not ok or not data then
    vim.notify("Feature Focus: No active session to export", vim.log.levels.WARN)
    return false
  end

  local json = vim.fn.json_encode(data)
  vim.fn.setreg("+", json)
  vim.notify(string.format("Feature Focus: Copied %d chars of JSON to clipboard", #json), vim.log.levels.INFO)
  return true
end

return M
