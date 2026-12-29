# Phase 1 — Save Format & Migration (`Sampay & Kape`)

## File Locations (`user://`)
- **Primary save:** `user://sampay_kape_save.json`
- **Last-known-good backup:** `user://sampay_kape_save.backup.json`
- **Staged temporary file:** `user://sampay_kape_save.json.tmp` (deleted after commit)
- **Settings (separate):** `user://sampay_kape_settings.json`

## Schema (`schema_version = 1`)

| Field | Type | Default | Validation Rule |
|---|---|---|---|
| `schema_version` | `int` | `1` | Used for migration (`< 1` triggers legacy `v0` migration) |
| `timestamp_unix` | `int` | local unix time | Local metadata only (no offline time penalty) |
| `state.current_day` | `int` | `1` | Must be numeric and `>= 1` |
| `state.coins` | `int` | `250` | Must be numeric and `>= 0` (negative rejected) |
| `state.shop_name` | `String` | `"Sampay & Kape"` | Non-empty trimmed string; falls back to default if blank |
| `state.unlocked_features` | `Array[String]` | `["laundry_basic"]` | Optional; defaults if missing |
| `state.tutorials_completed` | `Dictionary` | `{}` | Optional; defaults if missing |
| `state.completed_days_history` | `Array[Dictionary]` | `[]` | Optional; defaults if missing |

## Sample Save File (Documentation Only)

```json
{
  "schema_version": 1,
  "save_version": 1,
  "timestamp_unix": 1767000000,
  "state": {
    "current_day": 3,
    "coins": 520,
    "shop_name": "Sampay & Kape",
    "unlocked_features": ["laundry_basic"],
    "tutorials_completed": { "day1_laundry": true },
    "completed_days_history": []
  }
}
```

## Staged Write, Backup & Corruption Recovery
1. Serialize `GameState.to_save_dict()` to `*.json.tmp` and validate parse + types.
2. If an existing primary save is valid, copy it to `*.backup.json` (never overwrite a valid backup with a corrupt primary).
3. Write validated JSON to primary, delete `.tmp`, and re-validate primary before reporting success.
4. On load: try primary → if truncated/corrupt/wrong-type/negative coins, automatically recover from `*.backup.json` without deleting the corrupt primary → if both fail, restore safe defaults without crashing.
5. Legacy `v0` flat saves (`{"day": 4, "coins": 615}`) migrate cleanly to `v1` while filling missing optional keys with safe defaults.
