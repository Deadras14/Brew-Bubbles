# Sampay & Kape — Character & Visual Alignment QA Test Report

- **Engine:** Godot `4.8.stable.official.6b1d9928d`
- **Automated Test Suites:** **12 / 12 PASS (`TOTAL_FAILURES=0`)**
  - `phase_2_5_character_hud_test.gd`: **PASS** (`CAST_CHECKED=7`, zero mannequins, HUD bindings intact)
  - `phase_3_navigation_test.gd`: **PASS** (`53` NavMesh polygons, all stations reachable)
  - `phase_3_customer_flow_test.gd`: **PASS** (unique queue slots, `1.08 m` separation, clean exit)
  - `phase_3_collision_test.gd`: **PASS** (`6/6` cozy chibi characters grounded `1.64–1.75 m`, inside bounds)
  - `phase_1_state_test.gd`, `phase_1_save_test.gd`, `phase_1_settings_test.gd`: **PASS**
  - `phase_4_order_tests.gd`, `phase_4_laundry_tests.gd`, `phase_4_coffee_tests.gd`, `phase_4_day_flow_tests.gd`: **PASS**
  - `phase_5_feedback_tests.gd`: **PASS**
- **Live Godot 4.8 Screenshots Captured & Inspected:**
  - `godot_chibi_corrected_16x9.png` (cozy chibi cast in open-plan shop)
  - `godot_chibi_final_clean_16x9.png` (softened honey-oak floor, single clean `SAMPAY & KAPE` wall sign, zero debug UI)
  - `godot_chibi_compact_tutorial_16x9.png` (compact `420×46 px` tutorial pill)
- **Not Tested:** Physical Android/iOS hardware FPS & touch profiling (`NOT TESTED`).
- **Known Limitation:** Cozy chibi GLBs (`staff_*.glb`, `customer_*.glb`) are static/unrigged (`0` bones, `0` clips) and use safe procedural bob motion until rigged human-chibi GLBs are supplied.
