# Sampay & Kape — Phase 4 Save Schema & Recovery Strategy

## 1. Save Files (`user://`)
- Primary save: `user://sampay_kape_save.json`
- Last-known-good automatic backup: `user://sampay_kape_save.backup.json`
- Staged write temp file: `user://sampay_kape_save.json.tmp`
- Isolated settings file: `user://sampay_kape_settings.json`

## 2. Schema (`schema_version = 1`)
```json
{
  "schema_version": 1,
  "saved_at_unix": 1735449600,
  "state": {
    "current_day": 1,
    "in_game_minutes": 480,
    "coins": 250,
    "shop_name": "Sampay & Kape",
    "unlocked_features": [],
    "completed_tutorials": ["day1_laundry"],
    "day_history": [
      {
        "day": 1,
        "laundry_served": 3,
        "coffee_served": 0,
        "combos": 0,
        "coins_earned": 90
      }
    ]
  }
}
```

## 3. Active-Order Interruption & Recovery Strategy (Strategy B — Safe Checkpoint)
- **What is saved:** Authoritative `GameState` persistent fields (`current_day`, `coins`, `shop_name`, `completed_tutorials`, `unlocked_features`, `day_history`) saved atomically after every completed order handover and at end of day.
- **What is NOT serialized:** Transient scene `Node` references, `CustomerActor` instances, `NavigationAgent3D` paths, or mid-cycle station timers.
- **Why Strategy B is safe:**
  - On app restart or scene reload, `OrderManager` starts with empty active orders and all stations cleanly `AVAILABLE` — no washer, dryer, folding table, or espresso machine can ever remain permanently locked.
  - Because rewards are committed to `GameState` and saved **only** upon valid handover (with idempotent reward/combo guards), restarting mid-day never duplicates rewards or charges the player unfairly.
  - No punitive offline time decay is simulated while the app is closed.
- **Corruption & legacy migration:** Truncated/invalid primary JSON automatically recovers from `.backup.json` (`SaveManager.last_load_recovered_from_backup = true`); legacy `v0` saves (`{"day": 4, "coins": 510}`) migrate cleanly without losing progress.
