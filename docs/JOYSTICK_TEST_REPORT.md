# Sampay & Kape — Phase 6.5 Virtual Joystick Test Report

- **Control:** `ShopVirtualJoystick` (`res://scripts/ui/virtual_joystick.gd`)
- **Automated Verification (`phase_mobile_controls_test.gd` & `phase_6_5_input_ui_repair_test.gd`):**
  - Dead zone (`0.14`) filters micro-jitter to `Vector2.ZERO`: **PASS**
  - Diagonal input clamped & normalized (`magnitude <= 1.0`): **PASS**
  - Off-rect drag & release via `_input(event)` resets cleanly to `Vector2.ZERO`: **PASS**
  - Simultaneous multitouch (touch ID `0` held on joystick while touch ID `1` taps & releases `ContextualInteractButton`): **PASS**
  - End-to-end camera-relative `PlayerHelper` movement (`CharacterBody3D.move_and_slide()`, `WALK` ↔ `IDLE`, wall/furniture collision): **PASS**
  - Automatically disabled when any modal panel is open or app is paused: **PASS**
- **Physical Android / iOS Touchscreen Testing:** **NOT TESTED** (desktop macOS Godot 4.8 touch-event simulation only).
