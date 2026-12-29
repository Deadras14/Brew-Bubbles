# Sampay & Kape — Phase 6.5 Input, Joystick, Button & UI Repair Report

## Root Causes Identified & Fixed
1. **Missing `project.godot` Input Map actions:** Added `[input]` definitions for `move_up` (W / Up), `move_down` (S / Down), `move_left` (A / Left), `move_right` (D / Right), `interact` (E), and `pause_back` (Escape) in `res://project.godot`.
2. **Virtual Joystick off-rect drag & release sticking:** Upgraded `ShopVirtualJoystick` (`res://scripts/ui/virtual_joystick.gd`) to track captured `_active_touch_id` / `_mouse_active` globally in `_input(event)` once pressed inside `_gui_input(event)`. Sliding a thumb outside the joystick circle now continues smooth analog steering and is guaranteed to reset to `Vector2.ZERO` on release.
3. **Missing PC `E` Interact & `Escape` modal/pause navigation:** Wired `interact` (`E`) in `res://scripts/main.gd` to invoke the **exact same** `shop_hud.interact_button.trigger_interact()` used by the mobile button, and wired `pause_back` (`Escape`) to call `shop_hud.close_top_modal()` (or open `SettingsPanel` when no modal is open).
4. **Modal input-bleed hardening:** Set `mouse_filter = Control.MOUSE_FILTER_STOP` on all modal overlays (`ComingSoonOverlay`, `SettingsPanel`, `JournalAlbumScreen`, `DailyGoalsPanel`, `StoryDialoguePanel`) and ensured `SettingsPanel.open_panel()` sets `visible = true` explicitly.
5. **Pre-repair backup:** `sampay_kape_pre_phase6_5_backup.tar.gz` (`57 MB`).
