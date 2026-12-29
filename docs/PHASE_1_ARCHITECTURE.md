# Phase 1 — Core Architecture (`Sampay & Kape`)

## Autoload Singletons (`project.godot → Project Settings → Autoload`)

| Autoload | Script Path | Responsibility |
|---|---|---|
| `GameState` | `res://scripts/systems/game_state.gd` | Authoritative runtime & progression state (`current_day`, `in_game_minutes`, `shop_is_open`, `game_paused`, `coins`, `shop_name`, `unlocked_features`, `tutorials_completed`, `completed_days_history`) + duplicate-reward ledger. |
| `SaveManager` | `res://scripts/systems/save_manager.gd` | Staged offline JSON persistence under `user://`, automatic `.backup.json` preservation, schema validation, legacy `v0` migration, and backup recovery. |
| `SettingsManager` | `res://scripts/systems/settings_manager.gd` | Independent audio/comfort/accessibility preferences (`user://sampay_kape_settings.json`). |
| `AudioManager` | `res://scripts/audio/audio_manager.gd` | Configures `Master`, `Music`, `SFX`, `UI` buses, pooled SFX with anti-spam cooldown, daytime music loop, and app pause/resume. |

## Data Flow

```text
GameBalance (data/game_balance.gd)
        │
        ▼
   GameState (Autoload) ◄──► SaveManager (user://sampay_kape_save.json + .backup.json)
        │  signals: coins_changed, day_changed, time_changed, shop_open_state_changed, shop_name_changed
        ▼
  main.gd (Open-Plan Shop) ──► ShopHUD (CanvasLayer: display only, never owns currency)
```

## Open-Plan World Rule
`res://scenes/main.tscn` mounts **one continuous open-plan room** containing both the front-left Café zone and the back/right Laundry zone on a single shared floor, camera, navigation mesh (`ShopNavigation`), and HUD (`ShopHUD`).

## Checking Autoloads in Godot 4.8
1. Open **Project → Project Settings → Globals → Autoload**.
2. Confirm `GameState`, `SaveManager`, `SettingsManager`, and `AudioManager` are listed and enabled.
3. Use the **FileSystem** dock on the bottom-left to browse `res://scripts/systems/`, `res://scenes/`, and `res://tests/`.
