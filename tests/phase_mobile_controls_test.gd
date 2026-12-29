extends SceneTree

## Automated Test Suite: VirtualJoystick, ContextualInteractButton, Simultaneous Multitouch & Camera-Relative Movement

const JoystickScript = preload("res://scripts/ui/virtual_joystick.gd")
const InteractScript = preload("res://scripts/ui/contextual_interact_button.gd")

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures := 0

    # 1. Unit test VirtualJoystick dead zone, clamping, normalized diagonals, and multitouch independence
    var joy := JoystickScript.new()
    joy.size = Vector2(132.0, 132.0)
    root.add_child(joy)
    var btn := InteractScript.new()
    btn.size = Vector2(108.0, 114.0)
    root.add_child(btn)
    await process_frame

    var interact_fires := {"count": 0, "station": ""}
    btn.interact_pressed.connect(func(st: String, _act: String) -> void:
        interact_fires["count"] += 1
        interact_fires["station"] = st
    )

    # Dead zone test (3 px from center -> must remain Vector2.ZERO)
    var t_dead := InputEventScreenTouch.new()
    t_dead.index = 0
    t_dead.pressed = true
    t_dead.position = Vector2(69.0, 66.0)
    joy._gui_input(t_dead)
    if joy.output_vector != Vector2.ZERO:
        print("[MOBILE_TEST] FAIL dead zone output=", joy.output_vector)
        failures += 1

    # Drag diagonally far outside radius (touch ID 0) -> clamped magnitude <= 1.0
    var d_diag := InputEventScreenDrag.new()
    d_diag.index = 0
    d_diag.position = Vector2(180.0, 180.0)
    joy._gui_input(d_diag)
    if joy.output_vector.length() < 0.95 or joy.output_vector.length() > 1.01:
        print("[MOBILE_TEST] FAIL diagonal clamp len=", joy.output_vector.length())
        failures += 1

    # Simultaneous multitouch: while touch 0 holds joystick, touch 1 taps ContextualInteractButton!
    btn.set_context(true, "Use Washer", "washers_row", "wash")
    var t_btn := InputEventScreenTouch.new()
    t_btn.index = 1
    t_btn.pressed = true
    t_btn.position = Vector2(54.0, 42.0)
    btn._gui_input(t_btn)
    var t_btn_rel := InputEventScreenTouch.new()
    t_btn_rel.index = 1
    t_btn_rel.pressed = false
    t_btn_rel.position = Vector2(54.0, 42.0)
    btn._gui_input(t_btn_rel)

    if interact_fires["count"] != 1 or interact_fires["station"] != "washers_row" or joy.output_vector.length() < 0.95:
        print("[MOBILE_TEST] FAIL simultaneous multitouch count=", interact_fires["count"], " joy=", joy.output_vector)
        failures += 1

    # Release touch 0 on joystick -> returns to ZERO
    var t_rel := InputEventScreenTouch.new()
    t_rel.index = 0
    t_rel.pressed = false
    t_rel.position = Vector2(66.0, 66.0)
    joy._gui_input(t_rel)
    if joy.output_vector != Vector2.ZERO:
        print("[MOBILE_TEST] FAIL release did not reset joystick")
        failures += 1

    # Disabled Interact button must NOT fire
    btn.set_context(false, "Move Closer", "", "")
    if btn.trigger_interact():
        print("[MOBILE_TEST] FAIL disabled Interact button fired")
        failures += 1

    joy.queue_free()
    btn.queue_free()

    # 2. Integration test in live main.tscn: camera-relative movement & dynamic contextual labels
    var main_scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(main_scene)
    for _i in range(4):
        await process_frame

    var helper: PlayerHelper = main_scene.player_helper
    var hud: ShopHUD = main_scene.shop_hud
    # Helper starts near coffee counter (-4.2, 0, 1.5) -> contextual button enabled for coffee_counter
    if not hud.interact_button.context_enabled or hud.interact_button.context_station_id != "coffee_counter":
        print("[MOBILE_TEST] FAIL initial coffee context: ", hud.interact_button.context_label, " st=", hud.interact_button.context_station_id)
        failures += 1

    # Move helper to middle of open walkway far from stations -> "Move Closer" disabled
    helper.global_position = Vector3(-4.0, 0.0, 4.5)
    await process_frame
    if hud.interact_button.context_enabled or hud.interact_button.context_label != "Move Closer":
        print("[MOBILE_TEST] FAIL out-of-range context: ", hud.interact_button.context_label)
        failures += 1

    # Move helper near washers -> "Use Washer" enabled
    helper.global_position = Vector3(0.0, 0.0, -2.25)
    await process_frame
    if not hud.interact_button.context_enabled or hud.interact_button.context_label != "Use Washer":
        print("[MOBILE_TEST] FAIL washer context: ", hud.interact_button.context_label)
        failures += 1

    # Drive helper end-to-end through ShopHUD's VirtualJoystick -> main._process() -> PlayerHelper!
    var start_pos := helper.global_position
    hud.virtual_joystick.output_vector = Vector2(1.0, 0.0)
    for _i in range(12):
        await physics_frame
    if helper.global_position.x <= start_pos.x + 0.1 or helper.anim_state != CharacterActor.AnimState.WALK:
        print("[MOBILE_TEST] FAIL joystick movement pos=", helper.global_position, " anim=", helper.anim_state)
        failures += 1
    hud.virtual_joystick.reset_joystick()
    await process_frame
    await physics_frame

    main_scene.queue_free()
    print("[MOBILE_TEST] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
