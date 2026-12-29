# Sampay & Kape — Phase 2.5 UI Implementation Report

## 1. Reference-Inspired Rounded Mobile HUD (`scenes/ui/ShopHUD.tscn` / `scripts/ui/shop_hud.gd`)
Built with Godot `Control` containers, anchors, `MarginContainer` safe-area padding (`20 px` horizontal, `14 px` vertical), `NinePatchRect` / `TextureRect` cream panels, and original rounded icons from `res://assets/ui/icons/` and `res://assets/ui/panels/`:
- **Top-Left Status Capsule:** Clock icon, Day number (bound to `GameState.current_day`), time (bound to `DayController` / `8:00 AM` default), green **OPEN SHOP** / plum **CLOSE SHOP** toggle button.
- **Top-Center Shop Plaque:** Displays `GameState.shop_name` (defaults to `"SAMPAY & KAPE"`) and updates live via `GameState.shop_name_changed` alongside the 3D back-wall sign.
- **Top-Right Status Capsule:** Level/Day indicator + S-Coins balance bound directly to `GameState.coins` / `coins_changed`.
- **Left Side Controls:** **Goals** button (opens truthful preview/status modal when clicked) and **Settings** button (audio, reduced motion, reduced particles, UI scale, graphics quality).
- **Right Vertical Menu:** **Supplies**, **Staff**, **Journal**, **Boost**, and **Equip** — each uses its dedicated icon, rounded cream backing, teal pill label, and opens a truthful *"Coming in a later phase"* modal instead of faking unimplemented systems.
- **Bottom Action Shortcut Bar:** 5 large circular touch-friendly buttons (**Laundry Basket**, **Washer**, **Iron**, **Folded Towels**, **Order Hand-off**) with pressed/hover states and `UIMotion` feedback respecting `SettingsManager.reduced_motion`.

## 2. Responsiveness, Input Safety & Settings Integration
- Verified visually across **16:9** (`1280×720`), **20:9** (`1600×720`), and **4:3** (`1024×768`) landscape viewports with no clipping or overlap on core stations.
- Modal panels block world raycast taps (`ShopHUD.is_modal_open()`), and UI controls consume their own mouse/touch input.
- `SettingsManager.ui_scale` (`0.85–1.25`) is bound live to `ShopHUD._apply_ui_scale()`.
