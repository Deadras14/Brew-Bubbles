# Phase 4 — Implementation Report (`Sampay & Kape`)

## Prerequisite Audit Summary
- **Phase 0–3 verified:** Visual shop, modular GLBs, rounded HUD, `ShopNavigation`, `PlayerHelper`, `CustomerActor`, `CustomerVisitManager`, and all 3 Phase 3 test suites were present and working.
- **Missing prerequisite addressed cleanly:** `project.godot` did not yet have `GameState` or `SaveManager` autoloads; Phase 4 created a single authoritative `GameState` (`res://scripts/systems/game_state.gd`) and versioned `SaveManager` (`res://scripts/systems/save_manager.gd`) as project autoloads.

## Systems Implemented
1. **Centralized Balance & Catalog (`res://scripts/data/game_balance.gd`):** Houses all prices, processing durations, patience windows, combo bonus (`+15 S-Coins`), station counts, and Day 1–5 configurations.
2. **Authoritative State & Save Recovery (`game_state.gd`, `save_manager.gd`):** Single coin balance, duplicate-payment & duplicate-combo ledgers, versioned `v1` JSON save at `user://sampay_kape_save.json`, corrupted JSON recovery to safe defaults, and legacy `v0` save migration. Uses Checkpoint Strategy B (persists stable day/coins/tutorials/history; resets transient in-progress mid-day orders on reload so no station is ever locked forever).
3. **Order & Station Simulation (`order_data.gd`, `order_manager.gd`):**
   - Full Laundry chain (`Accept → Wash → Dry → Fold → Return`) with atomic 4-washer / 2-dryer / 2-folding reservation.
   - Full Coffee chain (`Accept → Brew → Add Milk/Ice → Serve`) with atomic espresso reservation and gentle wrong-topping correction.
   - Linked Combined Customers (`create_combined_orders`): coffee can be served while laundry washes; customer stays until all linked orders resolve; combo bonus granted once when both are served.
   - Audio hook signal (`audio_hook(event_name)`) ready for Phase 5 sound integration.
4. **Day Progression & UI (`day_controller.gd`, `order_board.gd`, `station_action_panel.gd`, `tutorial_overlay.gd`, `day_results_screen.gd`):**
   - Data-driven 8:00 AM–6:00 PM clock with pause/resume support, skippable Day 1–3 tutorial cues, live signal-driven `OrderBoard`, one-tap `StationActionPanel`, and `DayResultsScreen`.

## Deferred to Later Phases
- Weather & outdoor sampay (Phase 7), audio assets & VFX polish (Phase 5), customer stories & collection (Phase 6), staff hiring & shop upgrades (Phase 8), and physical mobile device profiling (Phase 10).
