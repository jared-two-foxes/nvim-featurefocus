# nvim-featurefocus

Feature Focus for Neovim — focus on a single function, class, or symbol across your workspace. Unrelated code dims or folds, and focused context can be exported for AI prompts.

## Architecture

`
lua/featurefocus/
├── init.lua           # Entry point, setup(), config defaults
├── config.lua         # User configuration
├── types.lua          # Type annotations
├── highlights.lua     # Highlight group definitions (dim, focus, callers)
├── lsp.lua            # LSP integration — symbol resolution, references
├── decoration.lua     # Dim/extmark engine for unfocused code
├── folding.lua        # Fold non-focused regions
├── session.lua        # Session lifecycle, multi-window state
├── export.lua         # AI context export (markdown, json)
└── ui.lua             # Commands, keybindings, statusline

plugin/
└── featurefocus.lua   # Deferred-loading guard script

doc/
└── featurefocus.txt   # Help documentation
`

## Conventions

- All source code in lua/featurefocus/
- Prefix internal functions with _
- Module returns a table M with public API
- Config uses vim.tbl_deep_extend with user overrides
- Commands registered via nvim_create_user_command
- Keybindings via vim.keymap.set with <Plug> mappings

## Toolchain

| Command | Value |
|---|---|
| BUILD_CMD | _(none)_ |
| TEST_CMD | _(none)_ |
| FMT_CHECK_CMD | _(none)_ |
| FMT_FIX_CMD | _(none)_ |
| LINT_CMD | _(none)_ |
| TYPECHECK_CMD | _(none)_ |
| GIT_WORKFLOW | trunk-based |
