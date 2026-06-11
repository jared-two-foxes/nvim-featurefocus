---
task_id: 08
title: Implement lsp.lua symbol resolution
phase: 2
priority: high
dependencies: 04,05
---
## Description
Implement lsp.lua wrapping vim.lsp API for symbol resolution and references.
## Acceptance Criteria
- resolve_symbol uses textDocument/documentSymbol + textDocument/definition
- get_references via textDocument/references
- get_callers filters references by different function scope
- All functions handle no LSP client gracefully
- Handles multi-client buffers
