# Phase 0 — Open-Plan Shop & Archive(3) Integration Report (`Sampay & Kape`)

## Project Detection
- **Existing Godot 4.8 project found** at `/Users/emerson/Sampay_Kape` with working Phase 0–5 systems (`GameState`, `SaveManager`, `SettingsManager`, `AudioManager`, `ShopNavigation`, `PlayerHelper`, `CustomerVisitManager`, `OrderManager`, `DayController`, `FeedbackManager`, `ShopHUD`). All working systems were preserved intact.

## Integration Summary
1. **Asset Organization:** Moved all 30 unique GLBs from loose `res://assets/` into `res://assets/models/{characters,cafe,laundry,environment,unclassified}/`, removed 7 exact byte-identical duplicate character GLBs and 315 loose auto-extracted sidecar/import files, and generated `res://docs/ASSET_MANIFEST.json`.
2. **Real Rigged Character Pipeline:** Upgraded `res://scripts/characters/character_actor.gd` to detect `Skeleton3D` and `AnimationPlayer` automatically and play real cozy clips (`Idle`, `Walk`, `Wave`, `Sitting Idle`, `Pick Up`, `Thinking`, `Shrug`) on `mannequin-man.glb` and `mannequin-woman.glb` (excluding all combat/death clips), with non-destructive `outfit_tint` variations and reusable `MannequinMan.tscn` / `MannequinWoman.tscn`.
3. **One Shared Open-Plan Café + Laundry Interior:** Updated `res://scripts/main.gd` to combine all 10 interior café GLBs (left/front-left) and all 13 laundry GLBs (back wall, center folding counter, right finishing/ironing zone) on **one shared open-plan timber floor** with zero dividing wall, clear walkways, and full compatibility with Phase 3–5 navigation, orders, VFX, and HUD.
4. **Storefront Preview:** Added `sidewalk-sign.glb` to `res://scripts/storefront_preview.gd`.
