# Sampay & Kape — Phase 5 Interactive Tutorial Flow

Implemented in `res://scripts/ui/tutorial_overlay.gd` (`TutorialOverlay`), bound to real `OrderManager` signals in `res://scripts/main.gd`, and persisted via `GameState` + `SaveManager`.

## 1. Design Principles
- **Compact & unobtrusive:** `420×46 px` cream pill (`12 px` text, compact `Next` / `Skip` buttons) anchored near top-center so it never covers the washers, folding table, café counter, or characters.
- **Real events only:** Advances automatically on real `OrderManager` signals (`order_created`, `wash_started`, `dry_started`, `coffee_brew_started`, `order_served`, `combo_bonus_awarded`). Never spawns fake orders or modifies currency/order state.
- **Skippable & replayable:** Players can tap **Skip** at any step, disable tutorials in **Settings**, or tap **Replay Tutorial** in **Settings** at any time.

## 2. Step Sequence by Day

| Key | Step | Trigger Event | Short Instruction |
|---|---|---|---|
| `day1_laundry` | 1 | Manual (`Next`) | Welcome to Sampay & Kape! Tap OPEN SHOP to welcome your first customer. |
| `day1_laundry` | 2 | `order_created` | Tap the Laundry Order card on the left to see what your customer needs. |
| `day1_laundry` | 3 | `wash_started` | Tap Load Washer to start washing the clothes. |
| `day1_laundry` | 4 | `dry_started` | Wash complete! Tap Move to Dryer to dry the clean laundry. |
| `day1_laundry` | 5 | `order_served` | Fold the dry clothes, then tap Serve / Return to finish! |
| `day2_coffee` | 1 | Manual (`Next`) | Day 2 — Kape Counter unlocked! Customers can now order coffee. |
| `day2_coffee` | 2 | `coffee_brew_started` | Tap a Coffee Order card, then tap Brew Coffee at the counter. |
| `day2_coffee` | 3 | `order_served` | Add Milk if requested, then tap Serve / Return! |
| `day3_combo` | 1 | Manual (`Next`) | Day 3 — Kape Habang Antay! Customers with ★ want both Laundry & Coffee. |
| `day3_combo` | 2 | `combo_completed` | Serve their Coffee while Laundry washes for a +15 S-Coin Combo Bonus! |
