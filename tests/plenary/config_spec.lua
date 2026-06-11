-- tests/plenary/config_spec.lua
-- Tests for featurefocus.config

local config = require("featurefocus.config")

describe("config", function()
  before_each(function()
    config.setup(nil)  -- reset to defaults
  end)

  it("provides default values", function()
    local c = config.get()
    assert.are.equal(0.3, c.dim_opacity)
    assert.are.equal("FeatureFocusDim", c.highlight_group)
    assert.are.equal("expr", c.fold_method)
    assert.is_true(c.auto_focus)
    assert.are.equal(50, c.max_session_history)
    assert.is_false(c.auto_fold)
    assert.is_true(c.include_references)
    assert.is_false(c.include_callee_defs)
    assert.are.equal(20, c.max_reference_files)
    assert.is_true(c.show_focus_border)
    assert.are.equal("markdown", c.export_format)
    assert.are.same({ "node_modules/*", ".git/*" }, c.exclude_patterns)
    assert.is_true(c.default_keymaps)
  end)

  it("merges user opts with defaults", function()
    config.setup({ dim_opacity = 0.5, auto_focus = false })
    local c = config.get()
    assert.are.equal(0.5, c.dim_opacity)
    assert.is_false(c.auto_focus)
    assert.are.equal("expr", c.fold_method)  -- from defaults
  end)

  it("ignores unknown keys", function()
    config.setup({ unknown_key = true })
    local c = config.get()
    assert.is_nil(c.unknown_key)
  end)

  it("clamps dim_opacity to [0, 1]", function()
    config.setup({ dim_opacity = -0.5 })
    assert.are.equal(0.3, config.get().dim_opacity)  -- falls back to default

    config.setup({ dim_opacity = 1.5 })
    assert.are.equal(0.3, config.get().dim_opacity)

    config.setup({ dim_opacity = 0 })
    assert.are.equal(0, config.get().dim_opacity)

    config.setup({ dim_opacity = 1 })
    assert.are.equal(1, config.get().dim_opacity)
  end)

  it("validates max_session_history is a positive integer", function()
    config.setup({ max_session_history = -5 })
    assert.are.equal(50, config.get().max_session_history)

    config.setup({ max_session_history = 3.5 })
    assert.are.equal(50, config.get().max_session_history)

    config.setup({ max_session_history = 100 })
    assert.are.equal(100, config.get().max_session_history)
  end)

  it("M.get returns a copy that can be mutated independently", function()
    config.setup({ dim_opacity = 0.7 })
    local c1 = config.get()
    local c2 = config.get()
    c1.dim_opacity = 999
    assert.are.equal(0.7, c2.dim_opacity)
  end)
end)
