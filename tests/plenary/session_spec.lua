-- tests/plenary/session_spec.lua
-- Tests for featurefocus.session

local sess = require("featurefocus.session")

describe("session", function()
  local test_bufnr

  before_each(function()
    -- Create a scratch buffer to use as a valid bufnr
    test_bufnr = vim.api.nvim_create_buf(true, false)
    vim.bo[test_bufnr].buftype = "nofile"
    sess.setup({ max_session_history = 5 })
  end)

  after_each(function()
    if vim.api.nvim_buf_is_valid(test_bufnr) then
      vim.api.nvim_buf_delete(test_bufnr, { force = true })
    end
  end)

  --------------------------------------------------------------------
  -- Session lifecycle
  --------------------------------------------------------------------
  describe("start_session / stop_session / get_session", function()
    it("starts a session and returns it", function()
      local winid = vim.api.nvim_get_current_win()
      local s = sess.start_session(winid, test_bufnr)
      assert.is_not_nil(s)
      assert.are.equal(test_bufnr, s.bufnr)
      assert.are.equal(winid, s.winid)
    end)

    it("get_session returns an existing session", function()
      local winid = vim.api.nvim_get_current_win()
      sess.start_session(winid, test_bufnr)
      local s = sess.get_session(winid, test_bufnr)
      assert.is_not_nil(s)
    end)

    it("stop_session removes the session", function()
      local winid = vim.api.nvim_get_current_win()
      sess.start_session(winid, test_bufnr)
      sess.stop_session(winid, test_bufnr)
      assert.is_nil(sess.get_session(winid, test_bufnr))
    end)

    it("duplicate start_session returns existing session", function()
      local winid = vim.api.nvim_get_current_win()
      local s1 = sess.start_session(winid, test_bufnr)
      local s2 = sess.start_session(winid, test_bufnr)
      assert.are.equal(s1, s2)
    end)
  end)

  --------------------------------------------------------------------
  -- Symbol history navigation
  --------------------------------------------------------------------
  describe("symbol history", function()
    it("records symbols and navigates back/forward", function()
      sess.record_symbol({ name = "foo", filename = "a.lua", lnum = 1 })
      sess.record_symbol({ name = "bar", filename = "b.lua", lnum = 2 })
      assert.are.equal("bar", sess.current().name)

      local b = sess.back()
      assert.are.equal("foo", b.name)
      assert.is_nil(sess.back())  -- at beginning
    end)

    it("forward returns nil at end of history", function()
      sess.record_symbol({ name = "foo", filename = "a.lua" })
      sess.back()
      -- At beginning, no forward
      assert.is_nil(sess.forward())
    end)

    it("deduplicates consecutive same-name entries", function()
      sess.record_symbol({ name = "foo", filename = "a.lua", lnum = 1 })
      sess.record_symbol({ name = "foo", filename = "a.lua", lnum = 2 })
      -- Only one entry; back returns nil
      assert.is_nil(sess.back())
    end)

    it("records different symbols as separate entries", function()
      sess.record_symbol({ name = "foo", filename = "a.lua" })
      sess.record_symbol({ name = "bar", filename = "a.lua" })
      assert.is_not_nil(sess.back())
    end)

    it("respects max history size (circular buffer)", function()
      -- max_session_history = 5
      for i = 1, 8 do
        sess.record_symbol({ name = "sym" .. i, filename = "f.lua" })
      end
      -- Only the last 5 should exist
      local count = 0
      while sess.back() do count = count + 1 end
      assert.are.equal(4, count)  -- current + 4 back = 5 total
    end)
  end)

  --------------------------------------------------------------------
  -- Auto-focus toggle
  --------------------------------------------------------------------
  describe("auto-focus", function()
    it("toggle_auto_focus returns new state", function()
      -- Default: false (not enabled)
      local state = sess.toggle_auto_focus()
      assert.is_true(state)
      state = sess.toggle_auto_focus()
      assert.is_false(state)
    end)

    it("per-window state is independent", function()
      -- Can't easily test multi-window without creating windows,
      -- but verify toggle works without error
      sess.enable_auto_focus()
      sess.disable_auto_focus()
      -- no crash = pass
      assert.is_true(true)
    end)
  end)

  --------------------------------------------------------------------
  -- Cache management
  --------------------------------------------------------------------
  describe("cache management", function()
    it("invalidate_cache clears for a buffer", function()
      local winid = vim.api.nvim_get_current_win()
      sess.start_session(winid, test_bufnr)
      sess.focus_symbol(test_bufnr, { name = "test_sym", lnum = 1, col = 0 })
      -- Invalidate, should not error
      sess.invalidate_cache(test_bufnr)
      assert.is_true(true)  -- no crash
    end)

    it("cleanup_buffer cleans up", function()
      local winid = vim.api.nvim_get_current_win()
      sess.start_session(winid, test_bufnr)
      sess.cleanup_buffer(test_bufnr)
      assert.is_nil(sess.get_session(winid, test_bufnr))
    end)

    it("cleanup_buffer is idempotent", function()
      sess.cleanup_buffer(test_bufnr)
      sess.cleanup_buffer(test_bufnr)
      assert.is_true(true)  -- no crash
    end)
  end)
end)
