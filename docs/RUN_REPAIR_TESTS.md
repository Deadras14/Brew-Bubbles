# Run Repair Tests in Godot 4.8

## Important first
1. Extract `Sampay_Kape_Repaired_Project.zip` into a new folder.
2. Open `project.godot` using Godot 4.8.
3. Let Godot finish importing all assets.
4. Read the Output and Debugger panels. Fix import/parser errors before running tests.
5. Keep a backup of your original project and user save.

## New focused regression tests
Run these from a terminal in the project folder:

```bash
godot --headless --path . --script res://tests/phase_repair_character_test.gd
godot --headless --path . --script res://tests/phase_repair_ui_wiring_test.gd
```

On some systems the executable may be named `godot4` or have a full path to the Godot 4.8 application binary.

The UI wiring test uses a separate `user://sampay_phase_repair_qa_save.json` file and removes its temporary QA save files on completion. Run it against a copy of the project first.

## Existing regression suite
Run each applicable test script after the focused repair tests:

```bash
godot --headless --path . --script res://tests/phase_1_state_test.gd
godot --headless --path . --script res://tests/phase_1_settings_test.gd
godot --headless --path . --script res://tests/phase_1_save_test.gd
godot --headless --path . --script res://tests/phase_2_5_character_hud_test.gd
godot --headless --path . --script res://tests/phase_3_navigation_test.gd
godot --headless --path . --script res://tests/phase_3_customer_flow_test.gd
godot --headless --path . --script res://tests/phase_3_collision_test.gd
godot --headless --path . --script res://tests/phase_4_order_tests.gd
godot --headless --path . --script res://tests/phase_4_laundry_tests.gd
godot --headless --path . --script res://tests/phase_4_coffee_tests.gd
godot --headless --path . --script res://tests/phase_4_day_flow_tests.gd
godot --headless --path . --script res://tests/phase_mobile_controls_test.gd
godot --headless --path . --script res://tests/phase_5_feedback_tests.gd
godot --headless --path . --script res://tests/phase_6_community_tests.gd
```

Some legacy tests may use the normal `user://sampay_kape_save.json`. Run them on a test copy and back up user progress first. Inspect each test script if it resets state.

## Manual visual QA in the editor
- Open the shop and inspect the player/helper from front, back, left, right and 3/4 angles.
- Confirm only one character visual model is present in the scene tree.
- Walk in all four directions and diagonals. Release the joystick and confirm Idle state.
- Confirm feet remain on the floor and the face is toward travel direction.
- Open each HUD screen: Goals, Settings, Supplies, Staff, Journal, Boost, Equipment.
- Close each screen with its close/back control.
- Try all five bottom station shortcuts.
- Test the contextual Interact button near and far from each station.
- Complete one laundry order.
- Complete one coffee order.
- Complete a combined laundry + coffee customer.
- Save, close and reopen; verify currency, supplies, day and progress.

## Physical mobile QA
Test on actual Android and iOS devices where available:
- simultaneous joystick + Interact touch
- left/right hand layout
- safe areas/notches
- touch targets
- pause/resume
- frame rate, heat and battery behaviour

## Reporting
For each test write PASS, FAIL, BLOCKED or NOT TESTED. Attach actual screenshots or screen recordings and the full Godot Output/error text for every failure.
