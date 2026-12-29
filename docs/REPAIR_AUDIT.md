# Sampay & Kape — Repair Audit

## Scope
Source inspected from the uploaded `Sampay_Kape.zip`. This repair pass targeted:
- duplicated/front-back character appearance
- strange character walk motion
- customer order lifetime versus generic visit patience
- unconnected HUD bottom shortcuts
- feature/menu buttons which appeared active but had no useful result
- station action correctness and service/supply feedback
- day result data presentation
- test coverage and resource path integrity

## Project inventory
- Godot project: `project.godot`
- GDScript files: 51
- TSCN scenes: 30
- Existing test scripts before this repair: 14
- New repair regression tests: 2
- Character model GLBs under `assets/models/characters`: 14
  - 12 human-like static chibi character models
  - 2 rigged robot/mannequin models

## Character finding
The human-like chibi GLBs are static separated-mesh models and do not contain Skeleton3D/skin animation clips. The robot mannequin files contain their own skeletons/animation libraries but are a different visual style. The repair does not retarget mannequin clips to the chibi models.

The supplied chibi face geometry is oriented toward local -Z. The actor controller's facing convention is local +Z. The visual model is rotated 180 degrees around Y to align the face with the controller's forward direction.

The previous customer spawn sequence added a default customer scene to the tree before applying the chosen character profile. That could load the default visual model and then replace it, leaving an old visual pending deletion for the rest of the frame. The profile is now applied before adding the character to the scene tree; model replacement also synchronously frees the old visual child.

## Movement finding
The chibi GLBs are not rigged. They cannot play a normal skeletal walk cycle. The prior full-body hop/tilt presentation was too exaggerated. For the models that contain separate arm/hand and leg/foot mesh pieces, the repair creates four procedural limb pivots and swings opposite arms/legs during movement while keeping the body upright and grounded. This is procedural mesh-part motion, not a skeletal animation clip. Models without separable limbs use a grounded upright glide fallback.

## Gameplay/UI findings
- Bottom shortcut buttons emitted `action_shortcut_pressed`; the main scene did not previously connect that signal to a handler.
- The supply, staff, boost and equipment menu paths were not useful live views. They now open clear live-information panels; supply purchases are functional transactions, while staff and equipment views are informational only.
- Journal and Goals are connected to their existing screens.
- The coffee topping panel showed both milk and ice even when only one was required. It now displays the recipe's required topping only.
- A direct instant "finish folding" UI action was removed; folding completes through its timer.
- Station action handlers now check shop state, station availability and helper proximity before advancing an order.
- Laundry order station routing has been separated by actual step (washer row, central folding, drop-off/handover).
- An order-driven customer is no longer timed out by the generic visit patience system while their accepted service remains active.
- Day summary now includes supply restock costs and the correct number of formatted values.
- The top-right star/level placeholder no longer incorrectly displays the current day as a shop level.

## Resource references
A source-file scan found 101 literal `res://` file references in GDScript/scenes/resources and no missing referenced source files. This is a static path check; Godot import/runtime validity still requires editor or CLI verification.

## Important remaining limitations
- The unrigged chibi models do not gain full skeletal animation through this repair. Procedural limb motion is a lightweight fallback.
- Staff hiring/wages/automatic task assignment are not implemented in this pass; Staff opens a truthful roster/status panel.
- Temporary shop boosts are not implemented; Boost opens a truthful inactive-status panel.
- Equipment upgrades are not implemented; Equipment shows live station occupancy.
- Supplies restocking is functional and consumes S-Coins. Actual stock consumption by laundry/coffee processes remains driven by the existing order systems.
- Physical Android/iOS touch, frame-rate and multitouch tests remain unperformed in this environment.
