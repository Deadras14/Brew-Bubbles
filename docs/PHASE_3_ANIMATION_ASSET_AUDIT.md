# Phase 3 — Character Animation Asset Audit (`Sampay & Kape`)

Inspected programmatically in **Godot `4.8.stable.official.6b1d9928d`** across all 12 character `.glb` files in `res://assets/models/characters/`.

## Audit Table

| Model Filename | Skeleton Present | Skin Present | Animation Clips | Forward / Up Axis | Raw Height / Origin | Scale Correction Needed | Suitable for Production Skeletal Animation | Limitation |
|---|---|---|---|---|---|---|---|---|
| `customer_mina.glb` | No | No | None (`[]`) | +Z / +Y | 1.92 m (`min.y=0.04`) | Normalized to 1.68 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `customer_ren.glb` | No | No | None (`[]`) | +Z / +Y | 1.92 m (`min.y=0.04`) | Normalized to 1.72 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `customer_lola.glb` | No | No | None (`[]`) | +Z / +Y | 2.07 m (`min.y=0.04`) | Normalized to 1.66 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `customer_tala.glb` | No | No | None (`[]`) | +Z / +Y | 1.92 m (`min.y=0.04`) | Normalized to 1.69 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `customer_jules.glb` | No | No | None (`[]`) | +Z / +Y | 1.92 m (`min.y=0.04`) | Normalized to 1.73 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `customer_iko.glb` | No | No | None (`[]`) | +Z / +Y | 1.92 m (`min.y=0.04`) | Normalized to 1.71 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `customer_child.glb` | No | No | None (`[]`) | +Z / +Y | 1.92 m (`min.y=0.04`) | Normalized to 1.38 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `staff_barista.glb` | No | No | None (`[]`) | +Z / +Y | 1.92 m (`min.y=0.04`) | Normalized to 1.70 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `staff_laundry.glb` | No | No | None (`[]`) | +Z / +Y | 1.92 m (`min.y=0.04`) | Normalized to 1.72 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `staff_manager.glb` | No | No | None (`[]`) | +Z / +Y | 2.07 m (`min.y=0.04`) | Normalized to 1.74 m, feet at `Y=0` | No | Static unrigged mesh; transform-based placeholder motion only |
| `customer_chibi_static.glb` | No | No | None (`[]`) | +Z / +Y | 1.66 m (`min.y=0.00`) | Preserved legacy stand-in | No | Static unrigged mesh |
| `staff_chibi_static.glb` | No | No | None (`[]`) | +Z / +Y | 1.66 m (`min.y=0.00`) | Preserved legacy stand-in | No | Static unrigged mesh |

## Animation Policy & Future Rig Pipeline

- **No skeletal animation is claimed.** All characters currently use safe, non-deforming root/pivot transform motion (`IDLE`, `WALK`, `CARRY_BASKET`, `CARRY_CUP`, `WORK`, `SIT`, `HAPPY`, `WAITING`, `DISAPPOINTED`) in `res://scripts/characters/character_actor.gd`.
- **Production upgrade path:** Replace each `.glb` with an original rigged glTF/GLB (`Skeleton3D` + skin weights + `idle`, `walk`, `carry`, `work`, `sit`, `happy`, `waiting` clips, authored in Blender or a properly licensed original source) and bind `AnimationPlayer` / `AnimationTree` inside `CharacterActor` without changing any manager or scene APIs.
