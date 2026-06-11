-- lua/featurefocus/ui.lua
-- Commands, keybindings, statusline integration

local M = {}
local registered = false

function M.setup(_opts)
  if registered then return end
  registered = true

  local lsp = require("featurefocus.lsp")
  local deco = require("featurefocus.decoration")
  local fold = require("featurefocus.folding")
  local sess = require("featurefocus.session")
  local export = require("featurefocus.export")

  --------------------------------------------------------------------
  -- Helper: get the focused symbol at cursor
  --------------------------------------------------------------------
  local function get_current_symbol()
    local bufnr = vim.api.nvim_get_current_buf()
    local cursor = vim.api.nvim_win_get_cursor(0)
    return lsp.resolve_symbol(bufnr, cursor[1] - 1, cursor[2])
  end

  --------------------------------------------------------------------
  -- Task 27: Core focus commands
  --------------------------------------------------------------------

   ---:FeatureFocus — resolve and focus current symbol
   vim.api.nvim_create_user_command("FeatureFocus", function()
     local bufnr = vim.api.nvim_get_current_buf()
     local symbol = get_current_symbol()
     if not symbol then
       vim.notify("Feature Focus: No symbol found at cursor", vim.log.levels.WARN)
       return
     end

     local session = sess.start_session(nil, bufnr)
     local focus_data = sess.focus_symbol(bufnr, symbol)
     if session then session.focus_data = focus_data end

     -- Apply dimming
     deco.clear_focus(bufnr)
     deco.apply_focus(bufnr, focus_data)

     -- Update neo-tree: dim non-matching files, expand matching paths
     local nt = require("featurefocus.neo-tree")
     nt.apply_filter(focus_data, bufnr)

     -- Clear any existing folds
     fold.clear_folds(bufnr)

     vim.notify(string.format("Feature Focus: Focusing '%s'", symbol.name or "?"), vim.log.levels.INFO)
   end, { force = true, desc = "Focus the symbol at the cursor position" })

  ---:FeatureFocusClear — clear decorations and folds
  vim.api.nvim_create_user_command("FeatureFocusClear", function()
    local bufnr = vim.api.nvim_get_current_buf()
    deco.clear_focus(bufnr)
    fold.clear_folds(bufnr)
    sess.stop_session(nil, bufnr)
    -- Clear neo-tree filtering
    local nt = require("featurefocus.neo-tree")
    nt.clear_filter()
    vim.notify("Feature Focus: Cleared", vim.log.levels.INFO)
  end, { desc = "Clear focus decorations and folds" })

  ---:FeatureFocusToggle — toggle auto-focus
  vim.api.nvim_create_user_command("FeatureFocusToggle", function()
    local on = sess.toggle_auto_focus()
    if on then
      vim.notify("Feature Focus: Auto-focus enabled", vim.log.levels.INFO)
    else
      vim.notify("Feature Focus: Auto-focus disabled", vim.log.levels.INFO)
    end
  end, { desc = "Toggle auto-focus mode" })

  --------------------------------------------------------------------
  -- Task 28: Navigation commands
  --------------------------------------------------------------------

  ---:FeatureFocusNext — move to next symbol in file (wraps)
  ---:FeatureFocusPrev — move to previous symbol in file (wraps)
  ---:FeatureFocusBack — navigate history back
  ---:FeatureFocusForward — navigate history forward

  local function _symbol_list(bufnr)
    local symbols = lsp.get_symbols(bufnr)
    if not symbols or #symbols == 0 then return {} end
    -- Flatten nested symbols into a flat list
    local flat = {}
    local function walk(list)
      for _, s in ipairs(list or {}) do
        table.insert(flat, s)
        if s.children then walk(s.children) end
      end
    end
    walk(symbols)
    return flat
  end

  vim.api.nvim_create_user_command("FeatureFocusNext", function(opts)
    local bufnr = vim.api.nvim_get_current_buf()
    local list = _symbol_list(bufnr)
    if #list == 0 then
      vim.notify("Feature Focus: No symbols in buffer", vim.log.levels.WARN)
      return
    end
    local cursor = vim.api.nvim_win_get_cursor(0)
    local count = opts.count or 1
    local current_idx = nil
    for i, s in ipairs(list) do
      if s.lnum and s.lnum >= cursor[1] then
        current_idx = i
        break
      end
    end
    if not current_idx then current_idx = 0 end
    local next_idx = ((current_idx + count - 1) % #list) + 1
    local target = list[next_idx]
     if target.lnum then
       pcall(vim.api.nvim_win_set_cursor, 0, { target.lnum, target.col or 0 })
       -- Focus the target symbol
       local session = sess.start_session(nil, bufnr)
       local focus_data = sess.focus_symbol(bufnr, target)
       if session then session.focus_data = focus_data end
       deco.clear_focus(bufnr)
       deco.apply_focus(bufnr, focus_data)
       local nt = require("featurefocus.neo-tree")
       nt.apply_filter(focus_data, bufnr)
       vim.notify(string.format("Feature Focus: → '%s'", target.name or "?"), vim.log.levels.INFO)
     end
   end, { desc = "Go to next symbol (wraps)", nargs = 0, count = 1 })

  vim.api.nvim_create_user_command("FeatureFocusPrev", function(opts)
    local bufnr = vim.api.nvim_get_current_buf()
    local list = _symbol_list(bufnr)
    if #list == 0 then
      vim.notify("Feature Focus: No symbols in buffer", vim.log.levels.WARN)
      return
    end
    local cursor = vim.api.nvim_win_get_cursor(0)
    local count = opts.count or 1
    local current_idx = nil
    for i = #list, 1, -1 do
      if list[i].lnum and list[i].lnum <= cursor[1] then
        current_idx = i
        break
      end
    end
    if not current_idx then current_idx = #list + 1 end
    local prev_idx = ((current_idx - count - 1 + #list * 100) % #list) + 1
    local target = list[prev_idx]
     if target.lnum then
       pcall(vim.api.nvim_win_set_cursor, 0, { target.lnum, target.col or 0 })
       local session = sess.start_session(nil, bufnr)
       local focus_data = sess.focus_symbol(bufnr, target)
       if session then session.focus_data = focus_data end
       deco.clear_focus(bufnr)
       deco.apply_focus(bufnr, focus_data)
       local nt = require("featurefocus.neo-tree")
       nt.apply_filter(focus_data, bufnr)
       vim.notify(string.format("Feature Focus: ← '%s'", target.name or "?"), vim.log.levels.INFO)
     end
   end, { desc = "Go to previous symbol (wraps)", nargs = 0, count = 1 })

  vim.api.nvim_create_user_command("FeatureFocusBack", function()
    local symbol = sess.back()
    if not symbol then
      vim.notify("Feature Focus: At beginning of history", vim.log.levels.WARN)
      return
    end
    vim.notify(string.format("Feature Focus: ← '%s'", symbol.name or "?"), vim.log.levels.INFO)
  end, { desc = "Navigate history back" })

  vim.api.nvim_create_user_command("FeatureFocusForward", function()
    local symbol = sess.forward()
    if not symbol then
      vim.notify("Feature Focus: At end of history", vim.log.levels.WARN)
      return
    end
    vim.notify(string.format("Feature Focus: → '%s'", symbol.name or "?"), vim.log.levels.INFO)
  end, { desc = "Navigate history forward" })

  --------------------------------------------------------------------
  -- Task 29: Folding commands
  --------------------------------------------------------------------

  ---:FeatureFocusFold — fold non-focused regions
  vim.api.nvim_create_user_command("FeatureFocusFold", function(opts)
    local bufnr = vim.api.nvim_get_current_buf()
    local session = sess.get_session(nil, bufnr)
    if not session or not session.focus_data then
      vim.notify("Feature Focus: No active focus session", vim.log.levels.WARN)
      return
    end

    if opts.bang then
      -- Bang: toggle fold state
      local active = fold.toggle_folds(bufnr, session.focus_data)
      vim.notify(active and "Feature Focus: Folding enabled" or "Feature Focus: Folding disabled", vim.log.levels.INFO)
      return
    end

    fold.apply_folds(bufnr, session.focus_data)
    vim.notify("Feature Focus: Non-focused regions folded", vim.log.levels.INFO)
  end, { desc = "Fold non-focused regions", bang = true })

  ---:FeatureFocusFoldCallers — fold to show only callers
  vim.api.nvim_create_user_command("FeatureFocusFoldCallers", function(opts)
    local bufnr = vim.api.nvim_get_current_buf()
    local session = sess.get_session(nil, bufnr)
    if not session or not session.focus_data then
      vim.notify("Feature Focus: No active focus session", vim.log.levels.WARN)
      return
    end
    if opts.bang then
      local active = fold.toggle_folds(bufnr, session.focus_data)
      vim.notify(active and "Feature Focus: Folding enabled" or "Feature Focus: Folding disabled", vim.log.levels.INFO)
      return
    end
    fold.fold_callers(bufnr, session.focus_data)
    vim.notify("Feature Focus: Folded to show callers only", vim.log.levels.INFO)
  end, { desc = "Fold to show only callers and focused symbol", bang = true })

   ---:FeatureFocusUnfold — unfold all
   vim.api.nvim_create_user_command("FeatureFocusUnfold", function()
     fold.unfold_all()
     vim.notify("Feature Focus: All folds opened", vim.log.levels.INFO)
   end, { desc = "Unfold all regions" })

  --------------------------------------------------------------------
  -- Task 30: Export commands
  --------------------------------------------------------------------

  ---:FeatureFocusExport — open markdown export in scratch buffer
  vim.api.nvim_create_user_command("FeatureFocusExport", function()
    -- Reuse existing export buffer if open
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_get_name(buf):find("featurefocus%-export%.md$") then
        vim.api.nvim_win_set_buf(0, buf)
        return
      end
    end
    export.export_and_open()
  end, { desc = "Open focus context as Markdown in scratch buffer" })

  ---:FeatureFocusExportClipboard — copy markdown to clipboard
  vim.api.nvim_create_user_command("FeatureFocusExportClipboard", function()
    export.copy_to_clipboard()
  end, { desc = "Copy focus context Markdown to clipboard" })

  ---:FeatureFocusExportJSON — copy JSON to clipboard
  vim.api.nvim_create_user_command("FeatureFocusExportJSON", function()
    export.export_clipboard_json()
  end, { desc = "Copy focus context as JSON to clipboard" })

  --------------------------------------------------------------------
  -- Task 31: <Plug> keybindings
  --------------------------------------------------------------------

  vim.keymap.set("n", "<Plug>(featurefocus-focus)", ":FeatureFocus<CR>",
    { desc = "Focus current symbol" })
  vim.keymap.set("n", "<Plug>(featurefocus-clear)", ":FeatureFocusClear<CR>",
    { desc = "Clear focus" })
  vim.keymap.set("n", "<Plug>(featurefocus-toggle)", ":FeatureFocusToggle<CR>",
    { desc = "Toggle auto-focus" })
  vim.keymap.set("n", "<Plug>(featurefocus-fold)", ":FeatureFocusFold<CR>",
    { desc = "Fold non-focused regions" })
  vim.keymap.set("n", "<Plug>(featurefocus-fold-callers)", ":FeatureFocusFoldCallers<CR>",
    { desc = "Fold to show callers only" })
  vim.keymap.set("n", "<Plug>(featurefocus-unfold)", ":FeatureFocusUnfold<CR>",
    { desc = "Unfold all" })
  vim.keymap.set("n", "<Plug>(featurefocus-back)", ":FeatureFocusBack<CR>",
    { desc = "Navigate history back" })
  vim.keymap.set("n", "<Plug>(featurefocus-forward)", ":FeatureFocusForward<CR>",
    { desc = "Navigate history forward" })
  vim.keymap.set("n", "<Plug>(featurefocus-next)", ":FeatureFocusNext<CR>",
    { desc = "Next symbol" })
  vim.keymap.set("n", "<Plug>(featurefocus-prev)", ":FeatureFocusPrev<CR>",
    { desc = "Previous symbol" })
  vim.keymap.set("n", "<Plug>(featurefocus-export)", ":FeatureFocusExport<CR>",
    { desc = "Export focus context" })
  vim.keymap.set("n", "<Plug>(featurefocus-export-clipboard)", ":FeatureFocusExportClipboard<CR>",
    { desc = "Export to clipboard" })
  vim.keymap.set("n", "<Plug>(featurefocus-export-json)", ":FeatureFocusExportJSON<CR>",
    { desc = "Export JSON to clipboard" })
end

return M


