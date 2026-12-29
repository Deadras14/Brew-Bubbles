# Sampay & Kape — Phase 6.5 PC & Mobile Input Compatibility Report

| Action | PC Input (Windows / macOS) | Mobile Input (Android / iOS) | Unified Underlying System | Status |
|---|---|---|---|---|
| Move Forward/Back/Left/Right | `WASD` or Arrow Keys (`move_up/down/left/right`) | `ShopVirtualJoystick` (bottom-left, analog + multitouch) | `PlayerHelper.set_manual_move_input(vec, camera)` | **PASS** (Desktop verified; physical mobile **NOT TESTED**) |
| Contextual Station / Order Action | `E` key (`interact`) | `ContextualInteractButton` (bottom-right, multitouch) | `shop_hud.interact_button.trigger_interact()` → `main._on_contextual_interact_pressed()` | **PASS** (Desktop verified; physical mobile **NOT TESTED**) |
| Close Top Modal / Pause | `Escape` key (`pause_back`) | Modal `Close` / `Done` / `Back` buttons | `shop_hud.close_top_modal()` / `settings_panel.open_panel()` | **PASS** |
| UI Navigation | Mouse click | Touch tap | Godot `Control` signals + `MOUSE_FILTER_STOP` on modals | **PASS** |
