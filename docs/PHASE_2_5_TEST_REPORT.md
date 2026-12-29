# Sampay & Kape — Phase 2.5 Test Report

## 1. Automated Verification (Godot 4.8.stable.official)
- **Phase 2.5 Character Cast, Animation Controller & HUD Suite (`res://tests/phase_2_5_character_hud_test.gd`):** **PASS** (`CAST_CHECKED=7 TOTAL_FAILURES=0`)
  - Verified all 7 reusable cast scenes instantiate with `Skeleton3D` (65 bones), `AnimationPlayer`, grounded feet, height `1.66–1.75 m`, and preserved `Joint_Graphite` surface 1.
  - Verified `CharacterAnimationController` plays real `Idle`, `Walk`, `Wave`, `Sitting Idle`, and `Pick Up` clips and excludes all combat/death clips.
  - Verified `ShopHUD` live binding to `GameState.shop_name` and modal input gating.
- **Full Regression Suite (Phase 1 ×3, Phase 3 ×3, Phase 4 ×4, Phase 5 ×1):** **11 / 11 PASS (`TOTAL_FAILURES=0`)**.

## 2. Visual Verification (Live Godot 4.8 Screenshots)
Reviewed actual rendered Godot 4.8 screenshots across 16:9 (`1280×720`), 20:9 (`1600×720`), and 4:3 (`1024×768`) landscape aspect ratios, plus café/laundry close-ups showing the rigged barista, laundry staff, helper, and complete HUD.

## 3. Honest NOT TESTED Scope
- **Physical Android & iOS devices:** **NOT TESTED** — touch feel, real-device FPS, and memory footprint on phones/tablets have not been profiled on hardware yet.
