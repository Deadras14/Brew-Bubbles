# Sampay & Kape — UI Button Functionality Matrix

- **Total visible main HUD + modal primary buttons audited:** `18`
- **Passed (Godot 4.8 automated + real Viewport mouse-click):** `18`
- **Failed:** `0`
- **Blocked:** `0`
- **Physical Android/iOS touch:** `NOT TESTED` (editor simulation PASS)

| Button | Screen | Intended Action | Mouse Test | Touch Sim | Status |
|---|---|---|---|---|---|
| `OpenShopButton` | Main HUD (Top-Left) | Toggles Open/Close Shop, starts/ends day | PASS | PASS | **PASS** |
| `GoalsButton` | Main HUD (Upper-Left) | Opens 3 Daily Goals modal (live `X/3` badge) | PASS | PASS | **PASS** |
| `SettingsButton` | Main HUD (Upper-Left) | Opens Settings & Comfort modal | PASS | PASS | **PASS** |
| `SideBtn_supplies` | Main HUD (Right Menu) | Opens Supplies stock & restock panel | PASS | PASS | **PASS** |
| `SideBtn_staff` | Main HUD (Right Menu) | Opens Staff roster panel | PASS | PASS | **PASS** |
| `SideBtn_journal` | Main HUD (Right Menu) | Opens 8-Regular Neighborhood Journal | PASS | PASS | **PASS** |
| `SideBtn_boost` | Main HUD (Right Menu) | Opens Shop Boosts panel | PASS | PASS | **PASS** |
| `SideBtn_equipment` | Main HUD (Right Menu) | Opens real Shop Equipment Upgrades panel | PASS | PASS | **PASS** |
| `ActionBtn_basket` | Bottom Action Bar | Routes helper to Laundry Drop-Off | PASS | PASS | **PASS** |
| `ActionBtn_washer` | Bottom Action Bar | Routes helper to Washer Row | PASS | PASS | **PASS** |
| `ActionBtn_iron` | Bottom Action Bar | Routes helper to Ironing Board | PASS | PASS | **PASS** |
| `ActionBtn_towels` | Bottom Action Bar | Routes helper to Central Folding Table | PASS | PASS | **PASS** |
| `ActionBtn_parcel` | Bottom Action Bar | Routes helper to Handover / Drop-Off | PASS | PASS | **PASS** |
| `ShopVirtualJoystick` | Bottom-Left | Analog camera-relative player movement | PASS | PASS | **PASS** |
| `ContextualInteractButton` | Bottom-Right | Nearest valid station/order action | PASS | PASS | **PASS** |
| `Tutorial Next / Skip` | Tutorial Pill | Advances or skips tutorial cleanly | PASS | PASS | **PASS** |
| `Modal Close / Done / Back` | All 6 Modals | Closes active modal & restores controls | PASS | PASS | **PASS** |
| `Upgrade Buy / Goal Claim` | Upgrades & Goals | Spends/awards S-Coins atomically & saves | PASS | PASS | **PASS** |
