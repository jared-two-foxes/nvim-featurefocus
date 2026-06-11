-- lua/featurefocus/lsp.lua
-- LSP integration — symbol resolution, references, callers, tree navigation
-- Wraps vim.lsp API with graceful no-client handling and multi-client support.

local M = {}

---@type integer[] Active LSP client ids (populated at setup)
M.client_ids = {}

--- Default request timeout in milliseconds
local REQUEST_TIMEOUT = 1000

-- Debounce state for cursor tracking
local _debounce_timer = nil
local _last_symbol_key = nil

---@type function|nil Callback fired when the symbol at cursor changes
M.on_symbol_changed = nil

function M.setup(opts)
  opts = opts or {}
  M.client_ids = opts.client_ids or {}
end

--- Get all LSP clients attached to a buffer.
---@param bufnr integer|nil (0 = current)
---@return vim.lsp.Client[]
local function _get_clients(bufnr)
  bufnr = bufnr or 0
  return vim.lsp.get_clients({ bufnr = bufnr })
end

--- Send an LSP request synchronously to all clients of a buffer.
--- Returns the first non-error result, or nil if all failed.
---@param bufnr integer
---@param method string LSP method name
---@param params table Request parameters
---@return table|nil
local function _request(bufnr, method, params)
  local clients = _get_clients(bufnr)
  if #clients == 0 then
    return nil
  end

  local ok, responses = pcall(vim.lsp.buf_request_sync, bufnr, method, params, REQUEST_TIMEOUT)
  if not ok or not responses then
    return nil
  end

  for _, response in pairs(responses) do
    if response.result and not response.error then
      return response.result
    end
  end
  return nil
end

--- Find the innermost DocumentSymbol at (line, col) in a symbol list.
---@param symbols table[]
---@param line integer 0-indexed
---@param col integer 0-indexed
---@return table|nil
local function _find_symbol_at(symbols, line, col)
  local best = nil
  local function walk(list)
    if not list then return end
    for _, sym in ipairs(list) do
      local r = sym.range or sym.selectionRange
      if r
        and r.start.line <= line and r["end"].line >= line
        and (r.start.line < line or r.start.character <= col)
        and (r["end"].line > line or r["end"].character >= col)
      then
        best = sym
        walk(sym.children)
      end
    end
  end
  walk(symbols)
  return best
end

--- Resolve the symbol at the given cursor position.
--- Uses documentSymbol then definition.
---@param bufnr integer
---@param line integer 0-indexed
---@param col integer 0-indexed
---@return table|nil SymbolInfo
function M.resolve_symbol(bufnr, line, col)
  bufnr = bufnr or 0
  line = line or (vim.api.nvim_win_get_cursor(0)[1] - 1)
  col = col or vim.api.nvim_win_get_cursor(0)[2]

  local symbols = _request(bufnr, "textDocument/documentSymbol", { textDocument = { uri = vim.uri_from_bufnr(bufnr) } })
  if not symbols or #symbols == 0 then
    if type(symbols) == "table" and #symbols > 0 and not symbols[1].range then
      for _, sym in ipairs(symbols) do
        if sym.location and sym.location.range
          and sym.location.range.start.line <= line
          and sym.location.range["end"].line >= line
        then
          return {
            name = sym.name,
            kind = sym.kind,
            filename = vim.uri_to_fname(sym.location.uri),
            lnum = sym.location.range.start.line + 1,
            col = sym.location.range.start.character,
            uri = sym.location.uri,
          }
        end
      end
    end
    return nil
  end

  local sym = _find_symbol_at(symbols, line, col)
  if not sym then return nil end

  local definition = _request(bufnr, "textDocument/definition", {
    textDocument = { uri = vim.uri_from_bufnr(bufnr) },
    position = { line = sym.selectionRange.start.line, character = sym.selectionRange.start.character },
  })

  local def_loc = definition
  if type(definition) == "table" then
    if definition.uri then
      def_loc = definition
    elseif #definition > 0 then
      def_loc = definition[1]
      if def_loc.targetUri then
        def_loc = { uri = def_loc.targetUri, range = def_loc.targetRange }
      end
    end
  end

  local sr = sym.selectionRange or sym.range
  -- Convert LSP named-style range (0-indexed) to array-style (1-indexed) for get_callers compatibility
  local range = nil
  if sym.range then
    range = {
      start = { sym.range.start.line + 1, sym.range.start.character },
      ["end"] = { sym.range["end"].line + 1, sym.range["end"].character },
    }
  end
  return {
    name = sym.name,
    kind = sym.kind,
    filename = vim.uri_to_fname(def_loc and def_loc.uri or vim.uri_from_bufnr(bufnr)),
    lnum = sr.start.line + 1,
    col = def_loc and def_loc.range and def_loc.range.start.character or sr.start.character,
    range = range,
    uri = def_loc and def_loc.uri or vim.uri_from_bufnr(bufnr),
  }
end

--- Get all references to a symbol.
---@param bufnr integer
---@param line integer 0-indexed
---@param col integer 0-indexed
---@return table[] FocusRange[]
function M.get_references(bufnr, line, col)
  bufnr = bufnr or 0
  line = line or (vim.api.nvim_win_get_cursor(0)[1] - 1)
  col = col or vim.api.nvim_win_get_cursor(0)[2]

  local locations = _request(bufnr, "textDocument/references", {
    textDocument = { uri = vim.uri_from_bufnr(bufnr) },
    position = { line = line, character = col },
    context = { includeDeclaration = true },
  })

  if not locations or type(locations) ~= "table" then
    return {}
  end

  local result = {}  ---@type FocusRange[]
  for _, loc in ipairs(locations) do
    local uri = loc.uri
    local r = loc.range
    if not uri and loc.targetUri then
      uri = loc.targetUri
      r = loc.targetRange
    end
    if uri and r then
      table.insert(result, {
        filename = vim.uri_to_fname(uri),
        lnum_start = r.start.line + 1,
        lnum_end = r["end"].line + 1,
        col_start = r.start.character,
        col_end = r["end"].character,
      })
    end
  end
  return result
end

--- Get callers: references outside the symbol---s own body.
---@param bufnr integer
---@param line integer 0-indexed
---@param col integer 0-indexed
---@param symbol_range table|nil { start = {line,col}, ["end"] = {line,col} }
---@return table[] FocusRange[]
function M.get_callers(bufnr, line, col, symbol_range)
  local all_refs = M.get_references(bufnr, line, col)
  if not symbol_range or not symbol_range.start then
    return all_refs
  end

  local callers = {}
  for _, ref in ipairs(all_refs) do
    local in_symbol = ref.lnum_start >= symbol_range.start[1]
      and ref.lnum_end <= symbol_range["end"][1]
    local same_file = ref.filename == vim.uri_to_fname(vim.uri_from_bufnr(bufnr))
    if not in_symbol or not same_file then
      table.insert(callers, ref)
    end
  end
  return callers
end

--- Flatten a symbol tree into a sorted flat list.
local function _flatten_tree(tree)
  local result = {}
  local function walk(list, depth)
    if not list then return end
    for _, sym in ipairs(list) do
      table.insert(result, { symbol = sym, depth = depth })
      walk(sym.children, depth + 1)
    end
  end
  walk(tree, 0)
  table.sort(result, function(a, b)
    local ar = a.symbol.range or a.symbol.selectionRange
    local br = b.symbol.range or b.symbol.selectionRange
    if ar.start.line ~= br.start.line then
      return ar.start.line < br.start.line
    end
    return ar.start.character < br.start.character
  end)
  return result
end

--- Get symbol tree for a buffer (DocumentSymbol[] or SymbolInformation[]).
---@param bufnr integer
---@return table[]|nil
function M.get_symbol_tree(bufnr)
  bufnr = bufnr or 0
  local raw = _request(bufnr, "textDocument/documentSymbol", { textDocument = { uri = vim.uri_from_bufnr(bufnr) } })
  if not raw or type(raw) ~= "table" then
    return nil
  end

  -- Hierarchical DocumentSymbol[] (v3.16+)
  if #raw > 0 and raw[1].range then
    local function tag(list, parent)
      if not list then return end
      for _, node in ipairs(list) do
        node.parent = parent
        node.depth = parent and parent.depth + 1 or 0
        tag(node.children or {}, node)
      end
    end
    tag(raw, nil)
    return raw
  end

  -- Flat SymbolInformation[] — build tree by containerName
  local by_container = {}
  local root = {}
  for _, sym in ipairs(raw) do
    if sym.location and sym.location.range then
      local node = {
        name = sym.name,
        kind = sym.kind,
        range = sym.location.range,
        selectionRange = sym.location.range,
        children = {},
        parent = nil,
        depth = 0,
        tags = sym.tags,
      }
      if sym.containerName and sym.containerName ~= "" then
        by_container[sym.containerName] = by_container[sym.containerName] or {}
        table.insert(by_container[sym.containerName], node)
      else
        table.insert(root, node)
      end
    end
  end

  local function attach(parents)
    for _, parent in ipairs(parents) do
      local kids = by_container[parent.name]
      if kids then
        for _, kid in ipairs(kids) do
          kid.parent = parent
          kid.depth = parent.depth + 1
          table.insert(parent.children, kid)
        end
        attach(kids)
      end
    end
  end
  attach(root)
  return root
end

--- Get next symbol after cursor (wraps to first).
---@param bufnr integer
---@param line integer 0-indexed
---@param col integer 0-indexed
---@return table|nil
function M.get_next_symbol(bufnr, line, col)
  bufnr = bufnr or 0
  line = line or (vim.api.nvim_win_get_cursor(0)[1] - 1)
  col = col or vim.api.nvim_win_get_cursor(0)[2]

  local tree = M.get_symbol_tree(bufnr)
  if not tree then return nil end

  local flat = _flatten_tree(tree)
  for i, entry in ipairs(flat) do
    local r = entry.symbol.range or entry.symbol.selectionRange
    if r and (r.start.line > line or (r.start.line == line and r.start.character > col)) then
      return entry.symbol
    end
  end
  return #flat > 0 and flat[1].symbol or nil
end

--- Get previous symbol before cursor (wraps to last).
---@param bufnr integer
---@param line integer 0-indexed
---@param col integer 0-indexed
---@return table|nil
function M.get_prev_symbol(bufnr, line, col)
  bufnr = bufnr or 0
  line = line or (vim.api.nvim_win_get_cursor(0)[1] - 1)
  col = col or vim.api.nvim_win_get_cursor(0)[2]

  local tree = M.get_symbol_tree(bufnr)
  if not tree then return nil end

  local flat = _flatten_tree(tree)
  for i = #flat, 1, -1 do
    local entry = flat[i]
    local r = entry.symbol.range or entry.symbol.selectionRange
    if r and (r.start.line < line or (r.start.line == line and r.start.character < col)) then
      return entry.symbol
    end
  end
  return #flat > 0 and flat[#flat].symbol or nil
end

--- CursorMoved callback with 150ms debounce.
function M.track_cursor()
  if _debounce_timer then
    _debounce_timer:close()
    _debounce_timer = nil
  end

  _debounce_timer = vim.defer_fn(function()
    local bufnr = vim.api.nvim_get_current_buf()
    local cursor = vim.api.nvim_win_get_cursor(0)
    local line = cursor[1] - 1
    local col = cursor[2]

    local key = string.format("%d:%d:%d", bufnr, line, col)
    if key == _last_symbol_key then return end
    _last_symbol_key = key

    local symbol = M.resolve_symbol(bufnr, line, col)
    if symbol and M.on_symbol_changed then
      M.on_symbol_changed(symbol)
    end
  end, 150)
end

return M
