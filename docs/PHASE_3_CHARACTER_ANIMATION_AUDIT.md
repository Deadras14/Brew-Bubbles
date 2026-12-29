# Sampay & Kape — Phase 3 Character & Animation Audit

## 1. Rigged Character Models Used in Live Navigation & Customer AI
Both `res://assets/models/characters/mannequin-man.glb` and `res://assets/models/characters/mannequin-woman.glb` import cleanly in **Godot 4.8** with:
- `Skeleton3D` (`65` bones) + `Skin` (`skin=true`)
- `AnimationPlayer` with **36** animation clips
- 2 material surfaces (`Shell_Blue`/`Shell_Coral` on surface 0, `Joint_Graphite` on surface 1)

## 2. Animation Policy & Verified Clips
- **Movement synchronization:** `CharacterBody3D` scripts drive world-space locomotion (`PlayerHelper`, `CustomerActor`), while in-place `AnimationPlayer` clips (`Idle`, `Walk`, `Sitting Idle`, `Wave`, `Thinking`, `Pick Up`, `Shrug`) animate the skeleton with `0.18 s` crossfading. Root motion is **not** applied on top of `CharacterBody3D.velocity`, preventing double-movement or root drift.
- **Excluded clips (never used in cozy shop gameplay):** `Block`, `Death`, `Fight Idle`, `Hit Reaction`, `Kick`, `Punch`, `Throw`, `Lunge`, `Plank`, `Push Up`, `Jumping Jacks`, `Squat`, `Sneak`, `Crouch`.
- **Orientation & scale:** Upright (+Y up), normalized to `1.65–1.75 m` with feet grounded at `y = 0.000 m`.
- **Licence status:** `NOT VERIFIED` (`Archive(3)` contained no licence documents).
