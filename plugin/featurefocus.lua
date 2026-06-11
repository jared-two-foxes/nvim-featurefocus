-- plugin/featurefocus.lua
-- Deferred-loading guard script for nvim-featurefocus
-- Uses nvim_create_autocmd to defer loading until UI is ready

if vim.g.loaded_featurefocus then
  return
end
vim.g.loaded_featurefocus = 1

-- Allow users to opt out of default keymaps
vim.g.featurefocus_default_keymaps = vim.g.featurefocus_default_keymaps or false

-- Detect Neovim version for 0.9 vs 0.10 branching
local is_nvim_010 = vim.fn.has("nvim-0.10") == 1

-- Create autocmd group for deferred loading
local augroup = vim.api.nvim_create_augroup("FeatureFocusDefer", { clear = true })

vim.api.nvim_create_autocmd("UIEnter", {
  group = augroup,
  once = true,
  callback = function()
    -- Wrap in pcall so a missing module does not break startup
    local ok, err = pcall(function()
      if not is_nvim_010 then
        vim.schedule(function()
          require("featurefocus").setup()
        end)
      else
        require("featurefocus").setup()
      end
    end)

    if not ok then
      vim.notify(string.format("nvim-featurefocus: failed to load — %s", err), vim.log.levels.ERROR)
    end
  end,
})

-- Stub command that triggers deferred loading on first use.
-- After setup() runs the real commands are registered by ui.lua.
vim.api.nvim_create_user_command("FeatureFocus", function()
  local ok, err = pcall(function()
    require("featurefocus").setup({})
  end)
  if not ok then
    vim.notify(string.format("FeatureFocus: %s", err), vim.log.levels.ERROR)
  end
end, {
  nargs = 0,
  desc = "Focus on the symbol at cursor position",
})
