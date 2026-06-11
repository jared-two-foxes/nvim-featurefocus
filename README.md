# Feature Focus — Neovim Plugin

Focus on a single function, class, or symbol across your workspace.
Unrelated code dims or folds, and focused context can be exported for AI prompts.

![Demo](https://img.shields.io/badge/Neovim-%3E%3D0.9-blueviolet)
![License](https://img.shields.io/github/license/iapetus911/nvim-featurefocus)

---

## What it does

1. **Place cursor** inside a function, class, or method.
2. **Run `:FeatureFocus`** — the plugin queries your language server to find the
   symbol and every reference across the workspace.
3. **Everything else dims** — non-focused code fades to configurable opacity.
4. **Optionally fold** — `:FeatureFocusFold` collapses non-focused regions so
   only relevant code is visible.
5. **Export to AI** — `:FeatureFocusExport` opens a structured Markdown document
   for use with AI prompts. JSON export also available.

---

## Requirements

- **Neovim >= 0.9** (0.10+ recommended)
- **An active language server** for the filetype you're editing (LSP must
  support `textDocument/documentSymbol` and `textDocument/references`)
- Optional clipboard tools: `win32yank`, `pbcopy`, `xclip`, or `+clipboard`

---

## Installation

### lazy.nvim ~
```lua
{
  "iapetus911/nvim-featurefocus",
  lazy = true,
  cmd = "FeatureFocus",
  keys = {
    { "<C-f><C-f>", desc = "Feature Focus" },
    { "<C-f><C-c>", desc = "Clear focus" },
  },
  opts = {},  -- default configuration
}
```

### paq ~
```lua
require("paq") { "iapetus911/nvim-featurefocus" }
require("featurefocus").setup({})
```

### vim-plug ~
```vim
Plug "iapetus911/nvim-featurefocus"
```
```lua
lua require("featurefocus").setup({})
```

---

## Setup

Call `setup()` in your `init.lua`:

```lua
require("featurefocus").setup({
  dim_opacity    = 0.3,    -- dimmed code opacity (0–1)
  auto_focus     = true,   -- auto-resolve symbol on CursorMoved
  auto_fold      = false,  -- auto-fold on focus
})
```

### All options

| Option | Default | Description |
|---|---|---|
| `dim_opacity` | `0.3` | Opacity for dimmed code (0=invisible, 1=normal) |
| `highlight_group` | `"FeatureFocusDim"` | Highlight group for dimmed lines |
| `fold_method` | `"expr"` | Folding method (`"expr"` or `"indent"`) |
| `auto_focus` | `true` | Auto-resolve symbol on CursorMoved |
| `max_session_history` | `50` | Max entries in navigation history |
| `auto_fold` | `false` | Auto-fold non-focused regions on focus |
| `include_references` | `true` | Include LSP references |
| `include_callee_defs` | `false` | Include callee definitions (slower) |
| `max_reference_files` | `20` | Cap on files scanned for references |
| `show_focus_border` | `true` | Sign column indicator on focused lines |
| `export_format` | `"markdown"` | `"markdown"` or `"json"` |
| `exclude_patterns` | `{"node_modules/*",".git/*"}` | Paths excluded from scanning |
| `default_keymaps` | `true` | Register `<Plug>` keybindings |

---

## Commands

| Command | Description |
|---|---|
| `:FeatureFocus` | Focus on symbol at cursor |
| `:FeatureFocusClear` | Clear focus decorations |
| `:FeatureFocusToggle` | Toggle auto-focus mode |
| `:FeatureFocusNext` | Go to next symbol in document (wraps) |
| `:FeatureFocusPrev` | Go to previous symbol in document (wraps) |
| `:FeatureFocusBack` | Navigate history back |
| `:FeatureFocusForward` | Navigate history forward |
| `:FeatureFocusFold` | Fold non-focused regions (`!` to toggle) |
| `:FeatureFocusFoldCallers` | Fold to show callers only (`!` to toggle) |
| `:FeatureFocusUnfold` | Unfold all (zR) |
| `:FeatureFocusExport` | Open Markdown export in scratch buffer |
| `:FeatureFocusExportClipboard` | Copy Markdown to clipboard |
| `:FeatureFocusExportJSON` | Copy JSON to clipboard |

---

## Keybindings

All mappings use `<Plug>` prefix for easy remapping:

```vim
nmap <leader>ff <Plug>(featurefocus-focus)
nmap <leader>fc <Plug>(featurefocus-clear)
nmap <leader>ft <Plug>(featurefocus-toggle)
nmap <leader>fn <Plug>(featurefocus-next)
nmap <leader>fp <Plug>(featurefocus-prev)
nmap <leader>fb <Plug>(featurefocus-back)
nmap <leader>fF <Plug>(featurefocus-forward)
nmap <leader>fz <Plug>(featurefocus-fold)
nmap <leader>fZ <Plug>(featurefocus-fold-callers)
nmap <leader>fu <Plug>(featurefocus-unfold)
nmap <leader>fe <Plug>(featurefocus-export)
nmap <leader>fE <Plug>(featurefocus-export-clipboard)
nmap <leader>fj <Plug>(featurefocus-export-json)
```

Full list of `<Plug>` mappings:
- `<Plug>(featurefocus-focus)`
- `<Plug>(featurefocus-clear)`
- `<Plug>(featurefocus-toggle)`
- `<Plug>(featurefocus-fold)`
- `<Plug>(featurefocus-fold-callers)`
- `<Plug>(featurefocus-unfold)`
- `<Plug>(featurefocus-back)`
- `<Plug>(featurefocus-forward)`
- `<Plug>(featurefocus-next)`
- `<Plug>(featurefocus-prev)`
- `<Plug>(featurefocus-export)`
- `<Plug>(featurefocus-export-clipboard)`
- `<Plug>(featurefocus-export-json)`

---

## Architecture

```
lua/featurefocus/
├── init.lua           # Entry point, setup(), config defaults
├── config.lua         # User configuration, validation
├── types.lua          # Type annotations (LuaLS)
├── highlights.lua     # Highlight groups (dim, focus, callers)
├── lsp.lua            # LSP integration — symbol resolution, references
├── decoration.lua     # Extmark-based dimming for unfocused code
├── folding.lua        # Fold non-focused regions
├── session.lua        # Session lifecycle, multi-window state, history
├── export.lua         # AI context export (markdown, json)
└── ui.lua             # Commands, keybindings, statusline
```

### Data flow

```
User triggers ":FeatureFocus"
        │
        ▼
lsp.resolve_symbol()     ← textDocument/documentSymbol
lsp.get_references()     ← textDocument/references
lsp.get_callers()        ← textDocument/references (inverted)
        │
        ▼ FocusData { focused, references, callers }
        │
        ▼
session.focus_symbol()
  ├── session.record_symbol() → history
  ├── decoration.apply_focus() → extmark dimming
  └── folding.apply_folds()  → (if requested)
        │
        ▼ User runs ":FeatureFocusExport"
        │
        ▼
export.export_markdown() → structured AI prompt
export.export_json()     → structured JSON data
```

---

## Contributing

For issues, features, and PRs: https://github.com/iapetus911/nvim-featurefocus

See `:help featurefocus` for full documentation.

---

## License

MIT
