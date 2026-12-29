# Sampay & Kape — Phase 6.5 Complete UI Button Functionality Matrix

Every visible HUD button was activated programmatically in live `res://scenes/main.tscn` (`res://tests/phase_6_5_input_ui_repair_test.gd`) and verified for its real state change and clean modal close via `Escape` / Close button:

| Button Node Name | Location | Signal / Callback | Verified State Change | Modal Close / Escape | Status |
|---|---|---|---|---|---|
| `OpenShopButton` | Top-Left HUD | `open_shop_toggled` → `main._on_open_shop_toggled` | Opens shop (`shop_is_open=true`), starts day clock & customers; second press closes shop & opens Day Results | `Escape` / button closes Day Results | **PASS** |
| `GoalsButton` | Upper-Left HUD | `goals_pressed` → `daily_goals_panel.open_goals()` | Opens 3 Daily Goals modal (`is_modal_open=true`), disables mobile controls | `Escape` / Close closes cleanly | **PASS** |
| `SettingsButton` | Upper-Left HUD | `settings_panel.open_panel()` | Opens Settings & Comfort modal, disables mobile controls | `Escape` / Done closes cleanly | **PASS** |
| `SideBtn_journal` | Right Vertical Menu | `side_menu_pressed("journal")` → `journal_album_screen.open_album()` | Opens 8-Regular Neighborhood Journal | `Escape` / Close closes cleanly | **PASS** |
| `SideBtn_supplies` | Right Vertical Menu | `side_menu_pressed("supplies")` | Opens live Supplies status panel | `Escape` / Close closes cleanly | **PASS** |
| `SideBtn_staff` | Right Vertical Menu | `side_menu_pressed("staff")` | Opens live Staff roster panel | `Escape` / Close closes cleanly | **PASS** |
| `SideBtn_boost` | Right Vertical Menu | `side_menu_pressed("boost")` | Opens live Boosts status panel | `Escape` / Close closes cleanly | **PASS** |
| `SideBtn_equipment` | Right Vertical Menu | `side_menu_pressed("equipment")` | Opens live Equipment status panel | `Escape` / Close closes cleanly | **PASS** |
| `ActionBtn_basket` | Bottom Action Bar | `action_shortcut_pressed("basket")` | Routes `PlayerHelper` to laundry drop-off station | N/A | **PASS** |
| `ActionBtn_washer` | Bottom Action Bar | `action_shortcut_pressed("washer")` | Routes `PlayerHelper` to washer row | N/A | **PASS** |
| `ActionBtn_iron` | Bottom Action Bar | `action_shortcut_pressed("iron")` | Routes `PlayerHelper` to ironing board | N/A | **PASS** |
| `ActionBtn_towels` | Bottom Action Bar | `action_shortcut_pressed("towels")` | Routes `PlayerHelper` to central folding table | N/A | **PASS** |
| `ActionBtn_parcel` | Bottom Action Bar | `action_shortcut_pressed("parcel")` | Routes `PlayerHelper` to handover/drop-off point | N/A | **PASS** |
| `ContextualInteractButton` | Bottom-Right HUD | `interact_pressed` → `main._on_contextual_interact_pressed` | Dynamic station/order action; disabled (`Move Closer`) out of range; `160 ms` debounce | N/A | **PASS** |
