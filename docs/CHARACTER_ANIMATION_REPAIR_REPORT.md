# Character Walk / Animation Repair Report

## Asset constraint
The 12 human-like chibi GLBs in the current project are static separated-mesh models with no Skeleton3D/skin animation libraries. The two mannequin GLBs are rigged, but they are robot-style characters and their 36 clips belong to their own rigs. They are not used as an animation donor for the human-looking chibi characters.

## Changes made
In `scripts/characters/character_actor.gd`:
- reduced idle bob amplitude/speed
- removed exaggerated whole-body pitch/roll/hopping during walk
- added a 180° visual-root orientation correction for the chibi local forward axis
- added procedural pivots for separate left/right leg/foot and arm/hand mesh parts where found
- alternates opposite arm/leg swing at a restrained gait rate
- keeps the main body upright and at floor height
- uses an upright grounded glide fallback for chibi models without separable limb parts
- keeps rigged models on their own imported AnimationPlayer clips; no cross-rig retargeting was added

The main chibi asset variants that have detected bilateral limb mesh parts include: Ren, Tala, laundry staff, barista staff, child customer, Mina, Jules, Lola and Iko. The static combined-geometry variants do not receive limb pivot motion and use the grounded fallback.

## Important limitation
This is procedural mesh-part motion, not a proper skeletal walk cycle. It should look less awkward than the former full-body hop/tilt, but it cannot provide full natural knee/ankle/foot articulation. For a polished character walk matching the reference game, the project needs a rigged human-like chibi model with a compatible walk animation, or a properly rigged/weighted derivative of the supplied chibi model. Do not apply robot mannequin clips to these chibi meshes.

## Runtime status
Not visually verified in Godot 4.8 in this session. The regression test is included but not executed because a Godot executable was unavailable.
