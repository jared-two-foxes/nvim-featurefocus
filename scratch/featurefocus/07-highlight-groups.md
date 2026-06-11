---
task_id: 07
title: Create highlight group definitions
phase: 1
priority: high
dependencies: 04,06
---
## Description
Create highlights.lua with FeatureFocusDim, FeatureFocusCurrentSymbol, FeatureFocusCaller groups.
## Acceptance Criteria
- FeatureFocusDim: fg from Normal with alpha approximation
- FeatureFocusCurrentSymbol links to Special
- FeatureFocusCaller links to Underlined
- Re-applied on ColorScheme event
- Fallback to cterm values if no true color
