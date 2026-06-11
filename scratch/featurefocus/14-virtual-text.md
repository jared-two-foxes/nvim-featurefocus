---
task_id: 14
title: Virtual text labels
phase: 3
priority: high
dependencies: 07,10,13
---
## Description
Virtual text indicators at reference/caller locations (reference, caller, focus).
## Acceptance Criteria
- Virtual text via virt_text on nvim_buf_set_extmark
- Uses FeatureFocusCaller/FeatureFocusReference highlights
- Cleared by M.clear_focus
- Uses separate namespace from dimming
- Falls back from overlay to eol position
