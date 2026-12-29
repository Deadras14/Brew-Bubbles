extends SceneTree

## REAL Viewport Mouse Click Test (dispatches actual InputEventMouseButton at button screen coordinates!)

func _init() -> void:
    call_deferred("_run")

func _find_button(root_node: Node, target_name: String) -> Control:
    if root_node is Control and root_node.name == target_name:
        return root_node as Control
    for c in root_node.get_children():
        var found := _find_button(c, target_name)
        if found != null:
            return found
    return null

func _click_at(canvas_pos: Vector2) -> void:
    var screen_pos: Vector2 = root.get_final_transform() * canvas_pos
    var down := InputEventMouseButton.new()
    down.button_index = MOUSE_BUTTON_LEFT
    down.pressed = true
    down.position = screen_pos
    down.global_position = screen_pos
    root.push_input(down)
    await process_frame
    var up := InputEventMouseButton.new()
    up.button_index = MOUSE_BUTTON_LEFT
    up.pressed = false
    up.position = screen_pos
    up.global_position = screen_pos
    root.push_input(up)
    await process_frame

func _run() -> void:
    var failures := 0
    var main_scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(main_scene)
    for _i in range(5):
        await process_frame

    var hud: ShopHUD = main_scene.shop_hud
    if hud.tutorial_overlay != null:
        hud.tutorial_overlay.visible = false
    await process_frame

    # 1. Real mouse click on OpenShopButton
    var open_btn := _find_button(hud, "OpenShopButton")
    var open_center := open_btn.get_global_rect().get_center()
    await _click_at(open_center)
    if not main_scene.shop_is_open:
        print("[MOUSE_TEST] FAIL real click on OpenShopButton at ", open_center)
        failures += 1
    else:
        print("[MOUSE_TEST] PASS real click on OpenShopButton at ", open_center)

    # 2. Real mouse click on GoalsButton
    var goals_btn := _find_button(hud, "GoalsButton")
    var goals_center := goals_btn.get_global_rect().get_center()
    await _click_at(goals_center)
    if not hud.daily_goals_panel.visible:
        print("[MOUSE_TEST] FAIL real click on GoalsButton at ", goals_center)
        failures += 1
    else:
        print("[MOUSE_TEST] PASS real click on GoalsButton at ", goals_center)
    hud.daily_goals_panel.close_goals()
    await process_frame

    # 3. Real mouse click on SettingsButton
    var set_btn := _find_button(hud, "SettingsButton")
    var set_center := set_btn.get_global_rect().get_center()
    await _click_at(set_center)
    if not hud.settings_panel.visible:
        print("[MOUSE_TEST] FAIL real click on SettingsButton at ", set_center)
        failures += 1
    else:
        print("[MOUSE_TEST] PASS real click on SettingsButton at ", set_center)
    hud.settings_panel.close_panel()
    await process_frame

    # 4. Real mouse click on SideBtn_journal
    var j_btn := _find_button(hud, "SideBtn_journal")
    var j_center := j_btn.get_global_rect().get_center()
    await _click_at(j_center)
    if not hud.journal_album_screen.visible:
        print("[MOUSE_TEST] FAIL real click on SideBtn_journal at ", j_center)
        failures += 1
    else:
        print("[MOUSE_TEST] PASS real click on SideBtn_journal at ", j_center)
    hud.journal_album_screen.close_album()
    await process_frame

    # 5. Real mouse click on ActionBtn_washer
    var w_btn := _find_button(hud, "ActionBtn_washer")
    var w_center := w_btn.get_global_rect().get_center()
    await _click_at(w_center)
    print("[MOUSE_TEST] Clicked ActionBtn_washer at ", w_center, " helper_state=", main_scene.player_helper.helper_state)

    # 6. Real mouse click on ContextualInteractButton
    var i_btn := hud.interact_button
    var i_center := i_btn.get_global_rect().get_center()
    var i_fired := {"ok": false}
    i_btn.interact_pressed.connect(func(_s: String, _a: String) -> void: i_fired["ok"] = true)
    await _click_at(i_center)
    if not i_fired["ok"]:
        print("[MOUSE_TEST] FAIL real click on ContextualInteractButton at ", i_center)
        failures += 1
    else:
        print("[MOUSE_TEST] PASS real click on ContextualInteractButton at ", i_center)

    main_scene.queue_free()
    print("[MOUSE_TEST] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
