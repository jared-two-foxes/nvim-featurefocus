-- tests/plenary/export_spec.lua
-- Tests for featurefocus.export

local export = require("featurefocus.export")
local sess = require("featurefocus.session")

describe("export", function()
  local test_bufnr

  before_each(function()
    export.setup({})
    sess.setup({ max_session_history = 5 })
    test_bufnr = vim.api.nvim_create_buf(true, false)
    vim.bo[test_bufnr].buftype = "nofile"
    -- Switch to test buffer
    vim.api.nvim_set_current_buf(test_bufnr)
    vim.api.nvim_buf_set_lines(test_bufnr, 0, -1, false, {
      "local function hello()",
      "  print(""world"")",
      "end",
      "",
      "local function other()",
      "  hello()",
      "end",
    })
  end)

  after_each(function()
    if vim.api.nvim_buf_is_valid(test_bufnr) then
      vim.api.nvim_buf_delete(test_bufnr, { force = true })
    end
  end)

  describe("export_markdown", function()
    it("returns nil when no session is active", function()
      assert.is_nil(export.export_markdown())
    end)

    it("returns a markdown string when focused", function()
      local winid = vim.api.nvim_get_current_win()
      sess.start_session(winid, test_bufnr)
      sess.focus_symbol(test_bufnr, {
        name = "hello",
        kind = "Function",
        lnum = 1,
        col = 0,
        filename = "test.lua",
      })
      local md = export.export_markdown()
      assert.is_not_nil(md)
      assert.is_true(md:find("Feature Focus Report") ~= nil)
      assert.is_true(md:find("hello") ~= nil)
      assert.is_true(md:find("Function") ~= nil)
    end)
  end)

  describe("export_json", function()
    it("returns nil when no session is active", function()
      assert.is_nil(export.export_json())
    end)

    it("returns structured data when focused", function()
      local winid = vim.api.nvim_get_current_win()
      sess.start_session(winid, test_bufnr)
      sess.focus_symbol(test_bufnr, {
        name = "hello",
        kind = "Function",
        detail = "A test function",
        lnum = 1,
        col = 0,
        filename = "test.lua",
      })
      local data = export.export_json()
      assert.is_not_nil(data)
      assert.are.equal("hello", data.active_symbol.name)
      assert.are.equal("Function", data.active_symbol.kind)
      assert.are.equal("A test function", data.active_symbol.detail)
      assert.are.equal(1, data.active_symbol.line)
    end)
  end)
end)
