# Sampay & Kape — PC & Mobile Input Report

- **PC (macOS / Windows):** `WASD` + Arrow keys (`move_up/down/left/right`), `E` (`interact` calling the exact same `interact_button.trigger_interact()`), `Escape` (`pause_back` closing top modal or opening Settings), and real mouse clicks verified with `phase_6_5_real_mouse_click_test.gd` (**PASS**).
- **Mobile (Android / iOS):** `ShopVirtualJoystick` (bottom-left, off-rect `_input` tracking + guaranteed release-to-center) + `ContextualInteractButton` (bottom-right, `160 ms` debounce) + simultaneous multitouch (`touch ID 0` + `touch ID 1`) verified in Godot 4.8 touch simulation (**PASS**).
- **Physical Android / iOS Device Testing:** **NOT TESTED** (no physical phone connected).
