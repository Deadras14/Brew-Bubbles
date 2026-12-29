# Phase 3 — Character Rig Audit, Animation Limitations & Test Report

**Engine:** Godot `4.8.stable.official.6b1d9928d`  
**Phase:** 3 — PlayerHelper, Customers & Character System

## 1. Character Rig & Animation Audit

Every `.glb` under `res://assets/models/characters/` was inspected programmatically in Godot 4.8:

- `customer_mina.glb`, `customer_ren.glb`, `customer_lola.glb`, `customer_tala.glb`, `customer_jules.glb`, `customer_iko.glb`, `customer_child.glb`, `staff_barista.glb`, `staff_laundry.glb`, `staff_manager.glb`, `customer_chibi_static.glb`, `staff_chibi_static.glb`:
  - **Skeletons (`Skeleton3D`):** `0`
  - **AnimationPlayers:** `0`
  - **Animation clips:** `[]`

**Limitation & Upgrade Path:**
- None of the supplied character GLBs are rigged or animated. No skeletal animation is claimed.
- `CharacterActor` implements a clean, temporary procedural root/pivot animation set (`IDLE`, `WALK`, `CARRY_BASKET`, `CARRY_CUP`, `WORK`, `SIT`, `HAPPY`, `WAITING`, `DISAPPOINTED`) plus carried prop attachment (`CarryAnchor`) and non-obscuring reaction bubbles (`ReactionBubble`).
- When rigged GLBs with `Skeleton3D` and `AnimationPlayer` clips are added later, they can replace the `.glb` paths in `Customer.tscn`, `Staff.tscn`, and `PlayerHelper.tscn` without changing any scene or manager APIs.

## 2. Navigation & Movement Architecture

- `ShopNavigation` (`NavigationRegion3D`) bakes a walkable `NavigationMesh` (`cell_size = 0.25`, `cell_height = 0.25`, `agent_radius = 0.38`) at startup from the floor plane and furniture obstacle boxes, paired with `StaticBody3D` wall and furniture colliders.
- `PlayerHelper` (`CharacterBody3D` + `NavigationAgent3D`) supports tap/click-to-move (`_unhandled_input` so HUD taps never trigger movement), displays a teal destination ring, walks to tapped stations, turns to face them, plays a short `WORK` animation, and returns to `IDLE`.
- `CustomerVisitManager` manages entrance/exit (`(-7.15, 0, 0.65)`), 4 reserved non-overlapping queue slots, 2 café seats + 2 waiting spots, and clean exit cleanup.
- `CustomerActor` runs the full visit state machine (`ENTERING → QUEUEING → ORDERING → WAITING_SEATED → GENTLE_REMINDER → RECEIVING_SERVICE / COMPLETED_COMBO → LEAVING_HAPPILY` or `LEAVING_PATIENCE_EXPIRED`) with stuck-timeout recovery so no customer stays stuck forever.

## 3. Verification Results

- **All 11 GDScript files (`--check-only`):** PASS (0 errors).
- **NavigationMesh bake:** PASS (`53` walkable polygons, 0 cell-size mismatch warnings after setting `0.25 / 0.25`).
- **PlayerHelper station movement & wall bounds:** PASS (walked `5.50 m` from coffee counter to `washers_row`, stayed inside shop walls, completed work animation, returned to `IDLE`).
- **Multi-customer queue test (3 customers):** PASS (minimum separation `1.08 m`, zero stacking).
- **Full customer visit (entrance → queue → seat → pickup → exit & cleanup):** PASS.
- **Patience exit & cleanup:** PASS.
- **Physical Android / iOS device touch & FPS profiling:** NOT TESTED (desktop Godot 4.8 verification only).
