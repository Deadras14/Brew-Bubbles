# Sampay & Kape — Phase 2.5 Character & Animation Audit

Inspected directly in **Godot 4.8** (`4.8.stable.official.6b1d9928d`) via `Skeleton3D`, `Skin`, `MeshInstance3D` surface material inspection, and live `AnimationPlayer` playback.

## 1. Rigged Character Models (Archive(3))
| Source GLB | Skeleton3D | Skin | Surfaces | Clips Count | Verified Cozy Clips Tested | Orientation / Scale | Licence Status |
|---|---|---|---|---|---|---|---|
| `assets/models/characters/mannequin-man.glb` | Yes (`65` bones) | Yes (`skin=true`) | 2 (`Shell_Blue`, `Joint_Graphite`) | 36 | `Idle`, `Walk`, `Wave`, `Sitting Idle`, `Pick Up`, `Thinking`, `Shrug` | Upright (+Y up); normalized to `1.72–1.75 m`, feet at `y = 0.000` | `NOT VERIFIED` |
| `assets/models/characters/mannequin-woman.glb` | Yes (`65` bones) | Yes (`skin=true`) | 2 (`Shell_Coral`, `Joint_Graphite`) | 36 | `Idle`, `Walk`, `Wave`, `Sitting Idle`, `Pick Up`, `Thinking`, `Shrug` | Upright (+Y up); normalized to `1.66–1.69 m`, feet at `y = 0.000` | `NOT VERIFIED` |

### Complete 36-Clip Inventory & Filtering Policy
- **Allowed cozy shop clips:** `Idle`, `Walk`, `Wave`, `Cheering`, `Clapping`, `Sitting Idle`, `Pick Up`, `Thinking`, `Look Around`, `Talking On Phone`, `Shrug`, `Bow`, `Pointing`.
- **Explicitly blocked in `CharacterAnimationController.EXCLUDED_CLIPS` (never used in normal shop gameplay):** `Block`, `Death`, `Fight Idle`, `Hit Reaction`, `Kick`, `Punch`, `Throw`, `Lunge`, `Plank`, `Push Up`, `Jumping Jacks`, `Squat`, `Sneak`, `Crouch`.

## 2. Earlier Static Chibi Models (Retained, Not Falsely Claimed as Animated)
The earlier starter chibi GLBs (`customer_mina.glb`, `customer_ren.glb`, `customer_lola.glb`, `customer_tala.glb`, `customer_jules.glb`, `customer_iko.glb`, `customer_child.glb`, `staff_barista.glb`, `staff_laundry.glb`, `staff_manager.glb`) contain **0 skeletons** and **0 animation clips**. They are retained in `assets/models/characters/` for reference; if assigned to `CharacterActor`, it falls back cleanly to gentle transform-based bob motion.

## 3. Safe Material Variant Strategy
Both rigged mannequins expose 2 material slots: Surface 0 (`Shell_Blue` / `Shell_Coral`) for outfit/shell and Surface 1 (`Joint_Graphite`) for articulated joints. `CharacterActor._apply_outfit_material()` overrides **only** the outfit surface and explicitly preserves `Joint_Graphite`, preventing accidental joint/skin recolouring. All 7 cast scenes are documented variants of these 2 canonical rigged bases (zero duplicate GLBs).
