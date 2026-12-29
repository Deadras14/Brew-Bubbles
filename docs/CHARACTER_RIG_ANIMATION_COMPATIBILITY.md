# Sampay & Kape — Character Rig & Animation Compatibility

- **Active Human-Like Chibi Cast (`staff_barista.glb`, `staff_laundry.glb`, `staff_manager.glb`, `customer_mina.glb`–`customer_child.glb`):**
  - `Skeleton3D`: None (`0` bones), `Skin`: None, `AnimationPlayer`: None (`0` clips).
  - Animation method: Safe, non-deforming procedural bob/walk/happy motion via `CharacterActor`.
  - **Zero mismatched mannequin animations** are attached to any chibi mesh.
- **Missing Asset Clearly Identified:** Rigged human-like chibi GLBs (with their own `Skeleton3D`, skin weights, and `Idle`/`Walk`/`Sitting Idle`/`Wave`/`Work` clips) are required to enable skeletal limb animation on the chibi cast.
- **Excluded Models (Retained as Rig Reference Only):** `mannequin-man.glb` and `mannequin-woman.glb` (`65` bones, `36` clips, `Archive(3)` licence `NOT VERIFIED`) are excluded from the visible human cast.
