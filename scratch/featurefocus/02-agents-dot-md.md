---
task_id: 02
title: Create AGENTS.md with toolchain config
phase: 0
priority: highest
dependencies: 01
---
## Description
Create AGENTS.md with full toolchain configuration table for pipeline-runner flow.
## Acceptance Criteria
- AGENTS.md exists at project root
- Contains ## Toolchain table with BUILD_CMD, TEST_CMD, FMT_CHECK_CMD, FMT_FIX_CMD, LINT_CMD, TYPECHECK_CMD, GIT_WORKFLOW
- Absent commands set to _(none)_
- GIT_WORKFLOW = trunk-based
