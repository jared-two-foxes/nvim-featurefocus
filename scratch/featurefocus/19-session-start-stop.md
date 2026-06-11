---
task_id: 19
title: Session start/stop tracking
phase: 5
priority: medium
dependencies: 04,09
---
## Description
Session management with start/stop lifecycle per buffer.
## Acceptance Criteria
- start_session(bufnr) creates/resumes session
- stop_session(bufnr) ends and saves to history
- get_session(bufnr) returns session or nil
- Sessions keyed by bufnr, stored in-memory
- Autocmd cleanup on BufWipeout
