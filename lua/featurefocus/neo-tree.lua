-- lua/featurefocus/neo-tree.lua
-- Neo-tree integration: dim non-matching files, expand only matching paths
-- This module is optional and only loaded if neo-tree is installed and enabled in config.

local M = {}

-- Namespace for dim extmarks on neo-tree buffer
local NS_ID = vim.api.nvim_create_namespace("featurefocus_neo_tree_dim")

-- Track current filter key to avoid redundant updates
local _current_filter_key = nil

-- Track whether we have active decoration on the neo-tree buffer
local _has_active_filter = false

function M.setup(config)
  -- Nothing to init at setup time; neo-tree is checked lazily
end

--- Compute a filter key from focus_data for dedup.
--- Only considers the set of unique file paths, not positions.
local function _filter_key(focus_data, bufnr)
  if not focus_data then return nil end
  local files = {}
  local function add(f)
    if f and f.filename and type(f.filename) == "string" then
      files[f.filename] = true
    end
  end
  add(focus_data.focused)
  for _, ref in ipairs(focus_data.references or {}) do
    if ref.filename then files[ref.filename] = true end
  end
  for _, caller in ipairs(focus_data.callers or {}) do
    if caller.filename then files[caller.filename] = true end
  end
  -- Also include the current buffer's file
  local current_file = vim.api.nvim_buf_get_name(bufnr or vim.api.nvim_get_current_buf())
  if current_file and current_file ~= "" then
    files[current_file] = true
  end

  local keys = vim.tbl_keys(files)
  table.sort(keys)
  return table.concat(keys, "|")
end

--- Get the neo-tree filesystem state (or nil if not available/not open).
local function _get_state()
  local ok, manager = pcall(require, "neo-tree.sources.manager")
  if not ok then return nil end
  local ok2, state = pcall(manager.get_state, "filesystem")
  if not ok2 or not state or not state.tree then return nil end
  return state
end

--- Collect unique file paths from focus_data (same logic as _filter_key).
local function _get_matching_paths(focus_data, bufnr)
  local paths = {}
  local function add(f)
    if f and f.filename and type(f.filename) == "string" then
      paths[f.filename] = true
    end
  end
  add(focus_data.focused)
  for _, ref in ipairs(focus_data.references or {}) do
    add(ref)
  end
  for _, caller in ipairs(focus_data.callers or {}) do
    add(caller)
  end
  local current_file = vim.api.nvim_buf_get_name(bufnr or vim.api.nvim_get_current_buf())
  if current_file and current_file ~= "" then
    paths[current_file] = true
  end
  return paths
end

--- Expand all ancestors of matching files in neo-tree.
local function _expand_matching(state, matching_paths)
  local tree = state.tree
  local ok, renderer = pcall(require, "neo-tree.ui.renderer")
  if not ok then return end

  -- 1. Collapse everything
  pcall(renderer.collapse_all_nodes, tree)

  -- 2. For each matching path, expand its ancestors
  for path, _ in pairs(matching_paths) do
    pcall(renderer.expand_to_node, state, path)
  end

  -- 3. Redraw to finalize
  pcall(renderer.redraw, state)
end

--- Apply dim extmarks on neo-tree buffer lines that don't match.
local function _apply_dims(state, matching_paths)
  local bufnr = state.bufnr
  if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then return end

  -- Clear previous dims on this buffer
  pcall(vim.api.nvim_buf_clear_namespace, bufnr, NS_ID, 0, -1)

  local tree = state.tree
  if not tree or not tree._ or not tree._.node_id_by_linenr then return end

  local node_map = tree._.node_id_by_linenr  -- linenr -> node_id

  -- Walk through all rendered lines and dim non-matching ones
  local line_count = vim.api.nvim_buf_line_count(bufnr)
  for lnum = 1, line_count do
    local node_id = node_map[lnum]
    if node_id then
      local node = tree:get_node(lnum)
      if node then
        local should_dim = true
        if node.type == "file" and matching_paths[node.path] then
          should_dim = false
        elseif node.type == "directory" then
          -- Check if any descendant is a matching file
          local dir_path = node.path:gsub("[/\\]$", "")  -- strip trailing separator
          for mp, _ in pairs(matching_paths) do
            if vim.startswith(mp, dir_path) then
              local rest = mp:sub(#dir_path + 1)
              if #rest == 0 or rest:sub(1, 1) == "/" or rest:sub(1, 1) == "\\" then
                should_dim = false
                break
              end
            end
          end
        end
        if should_dim then
          pcall(vim.api.nvim_buf_set_extmark, bufnr, NS_ID, lnum - 1, 0, {
            end_line = lnum,
            end_col = 0,
            hl_group = "FeatureFocusDim",
            hl_eol = true,
            priority = 5000,  -- Below other neo-tree highlights (git signs etc)
          })
        end
      end
    end
  end
end

--- Clear the neo-tree filter (remove dims, restore tree state).
local function _clear_dims(state)
  if not state or not state.bufnr then return end
  pcall(vim.api.nvim_buf_clear_namespace, state.bufnr, NS_ID, 0, -1)
end

--- Public API: Apply the neo-tree filter based on current focus data.
---@param focus_data table { focused, references, callers }
---@param bufnr integer|nil Buffer handle (defaults to current)
function M.apply_filter(focus_data, bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()

  -- Check config: skip if neo-tree integration is disabled
  local config = require("featurefocus.config").get()
  if not (config.neo_tree or {}).enabled then return end

  -- Dedup: skip if filter key hasn't changed
  local key = _filter_key(focus_data, bufnr)
  if key == _current_filter_key then return end
  _current_filter_key = key

  -- Get neo-tree state (optional dependency)
  local state = _get_state()
  if not state then return end

  local matching_paths = _get_matching_paths(focus_data, bufnr)

  -- Expand matching paths in tree
  _expand_matching(state, matching_paths)

  -- Apply dims after redraw
  _apply_dims(state, matching_paths)

  _has_active_filter = true
end

--- Public API: Clear the neo-tree filter.
function M.clear_filter()
  -- Check config: skip if neo-tree integration is disabled
  local config = require("featurefocus.config").get()
  if not (config.neo_tree or {}).enabled then return end

  local state = _get_state()
  if not state then return end

  _clear_dims(state)

  -- Note: We intentionally do NOT restore collapsed nodes here.
  -- The user might have manually collapsed/expanded things.
  -- If we want to restore, we would need to save the pre-filter state.
  -- For now, dims are cleared and the tree stays as-is.

  _current_filter_key = nil
  _has_active_filter = false
end

return M
