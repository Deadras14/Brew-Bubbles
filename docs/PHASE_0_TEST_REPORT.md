# Phase 0 — Integration Test Report (`Sampay & Kape`)

**Engine:** Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`)  
**Environment:** macOS desktop (automated headless test suites + live OpenGL Software Renderer screenshot capture)

## Verification Results

| Check | Status | Notes |
|---|---|---|
| All 30 unique Archive(3) GLBs import in Godot 4.8 | **PASS** | `INSPECTION_FAILED=0`; all embedded materials/textures resolved. |
| Rigged `mannequin-man.glb` & `mannequin-woman.glb` skeletons & 36 clips | **PASS** | `skel=1, clips=36` verified; cozy clips (`Idle`, `Walk`, `Sitting Idle`, `Pick Up`, `Wave`) bound cleanly; combat/death clips excluded. |
| All 8 automated Phase 3–5 regression tests | **PASS** | `phase_5_feedback_tests`, `phase_4_order/laundry/coffee/day_flow_tests`, `phase_3_navigation/customer_flow/collision_test` — all `0` failures. |
| Live Godot 4.8 open-plan screenshot review | **PASS** | Captured `godot_open_plan_archive3_16x9.png` confirming café + laundry on one open floor, rigged characters, and reference-matching HUD. |
| Physical Android / iOS device profiling | **NOT TESTED** | No physical mobile hardware connected. High-poly models (`village-bakery.glb`, `rhuf7ozl.glb`) are intentionally excluded from the mobile shop scene until decimated. |
