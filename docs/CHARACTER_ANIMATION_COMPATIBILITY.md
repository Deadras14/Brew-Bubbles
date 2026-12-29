# Sampay & Kape — Character Animation Compatibility Audit

| Character Scene | Mesh Source | Skeleton Source | Animation Source | Retarget Required | Tested Clips | Failed Clips | Root-Motion Method | Result |
|---|---|---|---|---|---|---|---|---|
| `PlayerHelper.tscn` (`Ate Mia`) | `staff_barista.glb` | None (static chibi) | Safe procedural root bob (`CharacterActor`) | N/A (unrigged) | Procedural idle/walk/work/happy bob | None | `CharacterBody3D` script locomotion | **PASS** (no mismatched mannequin rig) |
| `staff/barista_staff.tscn` | `staff_barista.glb` | None (static chibi) | Safe procedural root bob | N/A | Procedural idle | None | Static station stance | **PASS** |
| `staff/laundry_staff.tscn` | `staff_laundry.glb` | None (static chibi) | Safe procedural root bob | N/A | Procedural idle | None | Static station stance | **PASS** |
| `staff/shop_helper.tscn` | `staff_manager.glb` | None (static chibi) | Safe procedural root bob | N/A | Procedural idle | None | Static station stance | **PASS** |
| `customers/customer_variant_01..04.tscn` + `CustomerProfile` cast (`7` chibis) | `customer_mina.glb`, `customer_ren.glb`, `customer_lola.glb`, `customer_tala.glb`, `customer_jules.glb`, `customer_iko.glb`, `customer_child.glb` | None (static chibi) | Safe procedural root bob (`CharacterActor`) | N/A | Procedural idle/walk/sit/happy/waiting | None | `CharacterBody3D` + `NavigationAgent3D` | **PASS** (honestly unrigged; zero mismatched tracks) |
| `MannequinMan.tscn` / `MannequinWoman.tscn` *(rig reference only, NOT used in gameplay)* | `mannequin-man.glb` / `mannequin-woman.glb` | Own `Skeleton3D` (`65` bones) | Own embedded `AnimationPlayer` (`36` clips; combat/death excluded) | No | `Idle`, `Walk`, `Wave`, `Sitting Idle`, `Pick Up` | None | In-place clip + script locomotion | **PASS** (excluded from visible human cast) |

**Strict Policy Enforced:** Zero animation clips from `mannequin-man.glb` or `mannequin-woman.glb` are attached to any chibi mesh.
