# Phase 4 — Test Report (`Sampay & Kape`)

**Engine:** Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`)  
**Environment:** macOS desktop (automated headless test runners + OpenGL Software Renderer screenshot capture)

## Automated Test Suite Results

| Test Suite | Status | Verified Coverage |
|---|---|---|
| `res://tests/phase_4_order_tests.gd` | **PASS** (`0` failures) | Accept guard, early-serve guard, cancel releases station & awards 0 coins, duplicate order reward blocked, duplicate combo bonus blocked. |
| `res://tests/phase_4_laundry_tests.gd` | **PASS** (`0` failures) | Full laundry chain (`everyday_clothes` + `towels`), washer double-assignment blocked, early dryer transfer blocked, dryer double-assignment blocked, folding & handover, exact `+68 S-Coins`, all stations released. |
| `res://tests/phase_4_coffee_tests.gd` | **PASS** (`0` failures) | `milk_coffee` + `iced_coffee` flows, duplicate espresso brew blocked, wrong topping (`ice` on `milk_coffee`) rejected gently without destroying order, correct topping completes, exact `+56 S-Coins`, espresso machine released. |
| `res://tests/phase_4_day_flow_tests.gd` | **PASS** (`0` failures) | Combined Laundry+Coffee customer (coffee served while laundry washes, customer stays until laundry completes, `+15` combo awarded once, total `+65 S-Coins`), Day 1–5 configs, day timer pause/resume, end-of-day trigger, Save/Load round-trip, corrupted JSON recovery, legacy `v0` save migration. |
| `res://tests/phase_3_customer_flow_test.gd` & `phase_3_collision_test.gd` | **PASS** (`0` failures) | Phase 3 customer queue, seating, exit, scale, and wall bounds preserved. |

## Tests Not Performed
- **Physical Android & iOS touch / FPS profiling:** **NOT TESTED** (no physical mobile device connected; no mobile FPS claim is made).
- **Audio playback verification:** **NOT TESTED** (audio hooks are emitted by `OrderManager`, while production SFX/music are scheduled for Phase 5).
