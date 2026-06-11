---
task_id: 35
title: Tests for lsp.lua
phase: 9
priority: high
dependencies: 08,09,10
---
## Description
Unit tests with mocked LSP + optional integration tests.
## Acceptance Criteria
- Mocked resolve_symbol/get_references/focus_symbol
- Cache behavior tested
- Empty responses, timeouts handled
- Mock setup/teardown in before_each
