# Sampay & Kape — Phase 6 Save Schema & Migration

`SaveManager` (`res://scripts/systems/save_manager.gd`) persists Phase 6 progression inside `GameState.community_data` under `state.community_data` in `user://sampay_kape_save.json` (with staged `.tmp` writes and `.backup.json` automatic recovery):

```json
"community_data": {
  "discovered_ids": ["ate_mia", "kuya_ben", "tita_rose"],
  "rapport_points": {"ate_mia": 45},
  "visit_counts": {"ate_mia": 2},
  "unlocked_story_ids": ["ate_mia_1"],
  "completed_story_ids": ["ate_mia_1"],
  "unlocked_neighborhood_ids": ["unlock_herb_shelf"],
  "goals_day": 1,
  "active_goals": [
    {"id": "d1_laundry_1", "type": "laundry", "title": "First Clean Load", "target": 1, "current": 1, "reward": 20, "claimed": true}
  ]
}
```

## Backward-Compatible Migration
- Existing Phase 1–5 saves (which lack `community_data`) load cleanly without losing `current_day`, `coins`, `shop_name`, `tutorials_completed`, or `completed_days_history`, and `CommunityManager` automatically initializes fresh daily goals for the loaded `current_day`.
- No Node or Object references are serialized; all keys are stable string IDs.
