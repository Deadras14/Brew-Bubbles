# Character Face / Duplicate Visual Repair Report

## Findings
Two separate issues could contribute to a front/back or doubled-face appearance:

1. **Forward-axis mismatch:** the supplied human-like chibi GLBs have their facial/front geometry toward local `-Z`, while `CharacterActor.face_point()` and the movement controller use the actor's local `+Z` as forward.
2. **Transient duplicate visual during customer profile setup:** the customer scene could load its default Mina model in `_ready()`, then `apply_profile()` replaced that model. Using `queue_free()` meant the previous model could survive visually until the frame ended.

## Changes made
- Added `model_forward_yaw_degrees` (default 180°) to `scripts/characters/character_actor.gd`.
- Rotate only the instantiated character visual root, not the CharacterBody3D navigation/collision root.
- Apply the chosen customer profile before the customer enters the scene tree in `scripts/systems/customer_visit_manager.gd`.
- Remove an old visual model synchronously in `_load_character_model()` while retaining the carried-prop anchor.
- Added regression assertions for one visual model instance and the expected front direction in `tests/phase_repair_character_test.gd`.

## What this does not prove
The correction is source-level only until the model is opened in Godot and viewed from front, rear, both sides and 3/4 angles. If a particular GLB truly contains two separate face meshes or duplicated UV facial artwork, the model-specific mesh/material still needs a visual check. Do not delete a head mesh blindly.

## Required visual confirmation
- one character instance in the scene tree
- one intended head/face
- face visible from the front
- back of head has no facial features
- no overlapping default and profile model
- camera-facing reaction labels do not look like a second face
