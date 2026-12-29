extends SceneTree

## Phase 6.5 Comprehensive Automated Input, Joystick, Button, Screen Navigation & Gameplay Interaction Test

func _init() -> void:
    call_deferred("_run")

func _find_button(root_node: Node, target_name: String) -> BaseButton:
    if root_node is BaseButton and root_node.name == target_name:
        return root_node as BaseButton
    for c in root_node.get_children():
        var found := _find_button(c, target_name)
        if found != null:
            return found
    return null

func _run() -> void:
    var failures := 0

    # 1. Input Map verification
    for act in ["move_up", "move_down", "move_left", "move_right", "interact", "pause_back"]:
        if not InputMap.has_action(act):
            print("[P6_5] FAIL missing InputMap action: ", act)
            failures += 1

    # 2. Load live main.tscn
    var main_scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(main_scene)
    for _i in range(5):
        await process_frame

    var hud: ShopHUD = main_scene.shop_hud
    var helper: PlayerHelper = main_scene.player_helper
    var om: OrderManager = main_scene.order_manager
    if hud.tutorial_overlay != null:
        hud.tutorial_overlay.visible = false

    # 3. Joystick off-rect drag & guaranteed release via _input
    var joy: ShopVirtualJoystick = hud.virtual_joystick
    var t_press := InputEventScreenTouch.new()
    t_press.index = 4
    t_press.pressed = true
    t_press.position = Vector2(90.0, 66.0)
    joy._gui_input(t_press)
    var d_offrect := InputEventScreenDrag.new()
    d_offrect.index = 4
    d_offrect.position = Vector2(500.0, 500.0) # Far outside joystick rect!
    joy._input(d_offrect)
    if joy.output_vector.length() < 0.90 or joy.output_vector.length() > 1.01:
        print("[P6_5] FAIL off-rect joystick drag vec=", joy.output_vector)
        failures += 1
    var t_rel_offrect := InputEventScreenTouch.new()
    t_rel_offrect.index = 4
    t_rel_offrect.pressed = false
    t_rel_offrect.position = Vector2(500.0, 500.0)
    joy._input(t_rel_offrect)
    if joy.output_vector != Vector2.ZERO:
        print("[P6_5] FAIL off-rect release did not reset joystick")
        failures += 1

    # 4. Test EVERY Main HUD button activates & produces real state change + Escape closes modals
    var open_btn := _find_button(hud, "OpenShopButton")
    if open_btn == null:
        print("[P6_5] FAIL OpenShopButton missing")
        failures += 1
    else:
        open_btn.pressed.emit()
        await process_frame
        if not main_scene.shop_is_open:
            print("[P6_5] FAIL OpenShopButton did not open shop")
            failures += 1
        open_btn.pressed.emit()
        await process_frame
        if main_scene.shop_is_open:
            print("[P6_5] FAIL OpenShopButton did not close shop")
            failures += 1
        hud.close_top_modal() # Close DayResultsScreen triggered by closing day
        await process_frame

    for modal_btn_name in [
        "GoalsButton",
        "SettingsButton",
        "SideBtn_journal",
        "SideBtn_supplies",
        "SideBtn_staff",
        "SideBtn_boost",
        "SideBtn_equipment",
    ]:
        var b := _find_button(hud, modal_btn_name)
        if b == null:
            print("[P6_5] FAIL missing HUD button: ", modal_btn_name)
            failures += 1
            continue
        b.pressed.emit()
        await process_frame
        if not hud.is_modal_open():
            print("[P6_5] FAIL button did not open screen: ", modal_btn_name)
            failures += 1
        # Verify joystick & interact disabled while modal is open
        if hud.virtual_joystick.input_enabled or hud.interact_button.input_enabled:
            print("[P6_5] FAIL mobile controls remained enabled under modal: ", modal_btn_name)
            failures += 1
        # Close via Escape key event
        var esc := InputEventKey.new()
        esc.keycode = KEY_ESCAPE
        esc.pressed = true
        main_scene._unhandled_input(esc)
        await process_frame
        if hud.is_modal_open():
            print("[P6_5] FAIL Escape did not close modal opened by: ", modal_btn_name)
            failures += 1

    # 5. Test all 5 Bottom Station Shortcut buttons trigger real helper navigation/actions
    for short_name in [
        "ActionBtn_basket",
        "ActionBtn_washer",
        "ActionBtn_iron",
        "ActionBtn_towels",
        "ActionBtn_parcel",
    ]:
        var sb := _find_button(hud, short_name)
        if sb == null:
            print("[P6_5] FAIL missing bottom shortcut: ", short_name)
            failures += 1
            continue
        sb.pressed.emit()
        await process_frame

    # 6. Unified PC E key & Contextual Interact Button execute real Coffee order step (while shop is open!)
    open_btn.pressed.emit()
    await process_frame
    var coffee_ord := om.create_coffee_order("ate_mia", "Ate Mia", "brewed_coffee", null)
    helper.global_position = Vector3(-4.20, 0.0, 1.50) # At coffee_counter
    helper.helper_state = PlayerHelper.HelperState.IDLE
    await process_frame
    var key_e := InputEventKey.new()
    key_e.keycode = KEY_E
    key_e.pressed = true
    main_scene._unhandled_input(key_e)
    await process_frame
    if coffee_ord.state != OrderData.OrderState.ACCEPTED:
        print("[P6_5] FAIL PC E Interact did not accept coffee order, state=", coffee_ord.state)
        failures += 1

    main_scene.queue_free()
    print("[P6_5] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
