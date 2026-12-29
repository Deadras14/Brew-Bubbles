# Sampay & Kape — Two-Thumb Mobile Controls Layout

## 1. Landscape Control Arrangement (`ShopHUD`)
- **Bottom-Left:** `ShopVirtualJoystick` (`132×132 px`, translucent cream base, warm tan/mint ring, non-colour-only N/S/E/W ticks, mint/teal thumb knob).
- **Upper-Left:** `Goals` (with live `X/3` badge) & `Settings` shifted upward (`offset_top = -178`, `offset_bottom = 10`) so they never collide with the joystick.
- **Bottom-Right:** `ContextualInteractButton` (`108×114 px`, large circular cream tap emblem + high-contrast teal/gray contextual pill label).
- **Upper-Right:** Vertical utility menu (`Supplies`, `Staff`, `Journal`, `Boost`, `Equip`) shifted upward (`offset_top = -255`, `offset_bottom = 145`) with clean separation above the Interact button.
- **Bottom-Center:** Five circular station shortcuts in a rounded cream tray (`456×92 px`), clear of both thumb controls.
- **Left-Handed Mode (`SettingsManager.left_handed_controls`):** Swaps the Virtual Joystick to bottom-right and Contextual Interact Button to bottom-left automatically.

## 2. Multitouch & Input Ownership
- `ShopVirtualJoystick` tracks its own `_active_touch_id` (plus desktop mouse drag) and calls `accept_event()`.
- `ContextualInteractButton` tracks its own independent `_active_touch_id` (plus desktop click / `160 ms` debounce) and calls `accept_event()`.
- Left thumb can hold movement while right thumb taps Interact simultaneously without canceling each other or leaking raycasts into the 3D world.
- Both controls disable cleanly when paused or when any modal panel (`Journal`, `Goals`, `Settings`, `Story`, `Day Results`) is open.
