# Sampay & Kape — Character Visual Alignment & Rig Compatibility Report

## 1. Full `assets/` Character Model Scan (Godot 4.8.stable.official)
Every `.glb` under `res://assets/models/characters/` and `res://assets/models/unclassified/` was scanned and inspected directly in Godot 4.8:

| Model File | Visual Style | Meshes | Skeleton3D Bones | Skin | Animation Clips | Active In-Game Role |
|---|---|---|---|---|---|---|
| `staff_barista.glb` | Cozy human-like chibi (barista apron, natural skin/hair) | 30 | 0 | No | 0 | **Player Helper / Barista (`Ate Mia`)** |
| `staff_laundry.glb` | Cozy human-like chibi (laundry uniform, natural skin/hair) | 39 | 0 | No | 0 | **Laundry Staff (`Kuya Ben`)** |
| `staff_manager.glb` | Cozy human-like chibi (manager outfit, natural skin/hair) | 26 | 0 | No | 0 | **Shop Manager (`Tita Rose`)** |
| `customer_mina.glb` | Cozy human-like chibi female | 26 | 0 | No | 0 | **Customer (`Mina`)** |
| `customer_ren.glb` | Cozy human-like chibi male | 20 | 0 | No | 0 | **Customer (`Ren`)** |
| `customer_lola.glb` | Cozy human-like chibi female elder | 23 | 0 | No | 0 | **Customer (`Lola Nena`)** |
| `customer_tala.glb` | Cozy human-like chibi female | 22 | 0 | No | 0 | **Customer (`Tala`)** |
| `customer_jules.glb` | Cozy human-like chibi male | 34 | 0 | No | 0 | **Customer (`Jules`)** |
| `customer_iko.glb` | Cozy human-like chibi male | 22 | 0 | No | 0 | **Customer (`Iko`)** |
| `customer_child.glb` | Cozy human-like chibi child | 26 | 0 | No | 0 | **Customer (`Bimbi`)** |
| `mannequin-man.glb` | Articulated blue robot mannequin | 1 | 65 | Yes | 36 | **REMOVED from active gameplay cast** |
| `mannequin-woman.glb` | Articulated coral/red robot mannequin | 1 | 65 | Yes | 36 | **REMOVED from active gameplay cast** |
| `0d5pz78p.glb`, `5xn7g783.glb`, `rhuf7ozl.glb` | Unclassified non-rigged props | 1 | 0 | No | 0 | Unused (not human characters) |

## 2. Rig & Animation Compatibility Honesty
- **All blue/red robot mannequins have been removed from active gameplay** (`main.gd`, `customer_profile.gd`, `scenes/characters/customers/customer_variant_01..04.tscn`, `scenes/characters/staff/*.tscn`).
- **No mismatched animations were forced onto chibi models:** Because all 10 cozy human-like chibi GLBs currently have `0` bones and `0` animation clips, `CharacterActor` never binds the mannequin skeleton/clips to them. Instead, it uses safe, non-deforming root-transform motion (gentle idle bob, smooth walk step bob, cheerful bounce) while preserving their natural skin tones, hair, and outfits (`outfit_tint = Color.WHITE`).
- **Missing Assets Clearly Identified:** To enable real skeletal walk/wave/sit/work limb animations on the cozy chibi cast, the project still needs **rigged human-like chibi GLB files** (each exported with its own `Skeleton3D`, skin weights, and `Idle`/`Walk`/`Sitting Idle`/`Wave`/`Work` clips). Once supplied, they drop straight into `CharacterActor` without changing any scene or gameplay interface.

## 3. UI & Visual Cleanup Applied
- **Debug UI hidden in normal gameplay:** `Phase 3 QA` toggle button is now hidden by default (`F9` toggles it for QA testing).
- **Floating debug/name labels removed** from normal gameplay characters to match the clean cozy look of Image 1.
- **Compact tutorial banner:** Reduced `TutorialOverlay` to a sleek `420×46 px` top pill (`12 px` text, compact `Next`/`Skip` buttons).
