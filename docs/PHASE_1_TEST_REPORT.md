# Phase 1 — Test Report (`Sampay & Kape`)

**Engine:** Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`)  
**Environment:** macOS desktop headless test runners

## Automated Test Results (11 / 11 PASS — 0 Failures)

| Test Suite | Status | Verified Coverage |
|---|---|---|
| `res://tests/phase_1_state_test.gd` | **PASS** (`0` failures) | Fresh defaults (Day 1, 8:00 AM, 250 coins, `"Sampay & Kape"`), `add_coins`/`spend_coins` validation, signals, `open_shop`/`close_shop` preserving coins, `shop_name` validation. |
| `res://tests/phase_1_save_test.gd` | **PASS** (`0` failures) | No-save defaults, staged save + `.backup.json` creation, reload, truncated primary recovering from valid backup, wrong field type rejected, negative coins rejected, missing optional keys + legacy `v0` migration, explicit reset confirmation guard. |
| `res://tests/phase_1_settings_test.gd` | **PASS** (`0` failures) | Volume/comfort/UI-scale persistence, clamping, corrupted settings file does not corrupt `GameState`. |
| `res://tests/phase_3_*` (3 suites) | **PASS** (`0` failures) | Navigation, customer queueing/seating/exit, rigged character scale & floor alignment (`floor_y = 0.000 m`). |
| `res://tests/phase_4_*` (4 suites) | **PASS** (`0` failures) | Order guards, laundry chain, coffee chain, combined combo & Day 1–5 flow. |
| `res://tests/phase_5_feedback_tests.gd` | **PASS** (`0` failures) | Audio buses, WAV import, VFX lifecycle, haptics desktop no-op, event-driven tutorial. |

## Tests Not Performed
- **Physical Android & iOS device builds / touch / FPS profiling:** **NOT TESTED** (no physical device connected; desktop Godot `4.8.stable` only).
