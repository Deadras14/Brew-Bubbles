# Sampay & Kape — UI, Character & Mobile Controls Hotfix Test Report

- **Engine:** Godot `4.8.stable.official.6b1d9928d`
- **Mobile Controls & Multitouch Suite (`res://tests/phase_mobile_controls_test.gd`):** **PASS** (`TOTAL_FAILURES=0`)
  - Dead zone returns `Vector2.ZERO`; diagonal input clamped & normalized (`<= 1.0`).
  - Simultaneous multitouch verified: holding touch ID `0` on `ShopVirtualJoystick` while tapping & releasing touch ID `1` on `ContextualInteractButton` keeps joystick active and fires Interact exactly once.
  - Disabled `"Move Closer"` state blocks interaction.
  - Live `main.tscn` integration verified: dynamic contextual labels (`Use Coffee` → `Move Closer` → `Use Washer`) and camera-relative `PlayerHelper` movement (`WALK` state) driven end-to-end by `ShopHUD.virtual_joystick`.
- **Full Regression Suite (Phases 1, 2.5, 3, 4, 5, 6):** **14 / 14 PASS (`TOTAL_FAILURES=0`)**.
- **Physical Android & iOS Hardware Testing:** **NOT TESTED** (desktop macOS Godot 4.8 touch-event simulation only).
