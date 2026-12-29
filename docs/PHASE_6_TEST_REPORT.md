# Sampay & Kape — Phase 6 Test Report

- **Engine:** Godot `4.8.stable.official.6b1d9928d`
- **Phase 6 Automated Suite (`res://tests/phase_6_community_tests.gd`):** **PASS** (`REGULARS=8 TOTAL_FAILURES=0`)
  - Verified 8 unique regulars, 3 stories each (24 total), zero robot mannequins.
  - Verified Day 1 daily goals never require locked coffee or combo mechanics.
  - Verified favourite recognition, deduplicated rapport (duplicate order signal blocked), idempotent daily goal claiming (double claim blocked), story unlock at Lv 1 (`25 pts`), story completion rapport once (replay grants 0 extra), neighborhood unlock at 3 regulars, full Phase 6 save/load round-trip, and Phase 5 → Phase 6 save migration preserving coins & day.
- **Full Regression Suite (Phase 1 ×3, Phase 2.5 ×1, Phase 3 ×3, Phase 4 ×4, Phase 5 ×1):** **13 / 13 PASS (`TOTAL_FAILURES=0`)**.
- **Not Tested:** Physical Android & iOS touch/FPS profiling (`NOT TESTED`).
