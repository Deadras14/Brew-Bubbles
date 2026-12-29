# Sampay & Kape — Character Asset Inventory

Recursive scan of `res://assets/` (`.glb`, `.gltf`, `.fbx`, `.blend`, `.vrm`, `.dae`) verified in **Godot 4.8.stable.official**.

| Rank | Filename & Path | Source Pack | Appearance | Human vs Robot | Skeleton | Skin | Clips | Licence | Recommended Role |
|---|---|---|---|---|---|---|---|---|---|
| 1 | `assets/models/characters/staff_barista.glb` | Character/UI Pack | Cozy human-like chibi barista (apron, natural skin/hair) | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Player Helper / Barista (`Ate Mia`)** |
| 1 | `assets/models/characters/staff_laundry.glb` | Character/UI Pack | Cozy human-like chibi laundry staff (mint apron & cap) | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Laundry Staff (`Kuya Ben`)** |
| 1 | `assets/models/characters/staff_manager.glb` | Character/UI Pack | Cozy human-like chibi shop manager | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Shop Manager (`Tita Rose`)** |
| 1 | `assets/models/characters/customer_mina.glb` | Character/UI Pack | Cozy human-like chibi female | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Female Customer (`Mina`)** |
| 1 | `assets/models/characters/customer_ren.glb` | Character/UI Pack | Cozy human-like chibi male | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Male Customer (`Ren`)** |
| 1 | `assets/models/characters/customer_lola.glb` | Character/UI Pack | Cozy human-like chibi elder female | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Female Customer (`Lola Nena`)** |
| 1 | `assets/models/characters/customer_tala.glb` | Character/UI Pack | Cozy human-like chibi female | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Female Customer (`Tala`)** |
| 1 | `assets/models/characters/customer_jules.glb` | Character/UI Pack | Cozy human-like chibi male | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Male Customer (`Jules`)** |
| 1 | `assets/models/characters/customer_iko.glb` | Character/UI Pack | Cozy human-like chibi male | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Male Customer (`Iko`)** |
| 1 | `assets/models/characters/customer_child.glb` | Character/UI Pack | Cozy human-like chibi child | Human Chibi | No (`0`) | No | `0` | Project starter pack | **Child Customer (`Bimbi`)** |
| 3 | `assets/models/characters/mannequin-man.glb` | `Archive(3).zip` | Articulated blue robot mannequin (`Shell_Blue`, `Joint_Graphite`) | Robot Mannequin | Yes (`65`) | Yes | `36` | `NOT VERIFIED` | **Excluded from human cast** (retained as rig reference only) |
| 3 | `assets/models/characters/mannequin-woman.glb` | `Archive(3).zip` | Articulated coral robot mannequin (`Shell_Coral`, `Joint_Graphite`) | Robot Mannequin | Yes (`65`) | Yes | `36` | `NOT VERIFIED` | **Excluded from human cast** (retained as rig reference only) |
| 4 | `assets/models/characters/customer_chibi_static.glb`, `staff_chibi_static.glb` | Starter Pack | Earlier minimal static chibi | Human Chibi | No (`0`) | No | `0` | Project starter pack | Retained unused (superseded by the 10 detailed chibi models) |

## Missing Asset Clearly Identified
The project currently has **no rigged human-like chibi GLBs** (with `Skeleton3D`, skin weights, and embedded `Idle`/`Walk`/`Sitting Idle`/`Wave`/`Work` clips). To add skeletal limb animation to the chibi cast without reverting to robot mannequins, supply properly licensed rigged human-chibi GLBs.
