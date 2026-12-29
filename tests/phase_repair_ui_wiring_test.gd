extends SceneTree

## UI wiring regression test. Run on a duplicate/test copy because opening
## and closing the shop starts the DayController:
## godot --headless --path . --script res://tests/phase_repair_ui_wiring_test.gd

func _init() -> void:
    call_deferred("_run")

func _button(hud: ShopHUD, node_name: String) -> BaseButton:
    return hud.find_child(node_name, true, false) as BaseButton

func _run() -> void:
    var failures := 0
    var main_packed := load("res://scenes/main.tscn") as PackedScene
    if main_packed == null:
        print("[UI_REPAIR] FAIL main scene missing")
        quit(1)
        return

    # Use an isolated QA save path so this test never overwrites the player's
    # normal local save.
    var sm := root.get_node_or_null("SaveManager")
    var original_save_path := str(sm.get("save_path")) if sm != null else ""
    var qa_save_path := "user://sampay_phase_repair_qa_save.json"
    if sm != null:
        sm.set("save_path", qa_save_path)
    var gs := root.get_node_or_null("GameState")
    if gs != null:
        gs.call("reset_to_defaults")

    var main_node := main_packed.instantiate()
    root.add_child(main_node)
    for _i in range(24):
        await physics_frame

    var hud := main_node.get("shop_hud") as ShopHUD
    if hud == null:
        print("[UI_REPAIR] FAIL ShopHUD not found")
        main_node.queue_free()
        quit(1)
        return

    # Goals and Settings.
    var goals_btn := _button(hud, "GoalsButton")
    if goals_btn == null:
        print("[UI_REPAIR] FAIL Goals button missing")
        failures += 1
    else:
        goals_btn.pressed.emit()
        await process_frame
        if hud.daily_goals_panel == null or not hud.daily_goals_panel.visible:
            print("[UI_REPAIR] FAIL Goals screen did not open")
            failures += 1
        elif hud.daily_goals_panel.has_method("close_goals"):
            hud.daily_goals_panel.close_goals()

    var settings_btn := _button(hud, "SettingsButton")
    if settings_btn == null:
        print("[UI_REPAIR] FAIL Settings button missing")
        failures += 1
    else:
        settings_btn.pressed.emit()
        await process_frame
        if hud.settings_panel == null or not hud.settings_panel.visible:
            print("[UI_REPAIR] FAIL Settings screen did not open")
            failures += 1
        elif hud.settings_panel.has_method("close_panel"):
            hud.settings_panel.close_panel()

    # Every right-side menu button must open a real screen/panel.
    var menu_ids := ["supplies", "staff", "journal", "boost", "equipment"]
    for menu_id in menu_ids:
        var btn := _button(hud, "SideBtn_" + menu_id)
        if btn == null:
            print("[UI_REPAIR] FAIL side-menu button missing: ", menu_id)
            failures += 1
            continue
        btn.pressed.emit()
        await process_frame
        if menu_id == "journal":
            if hud.journal_album_screen == null or not hud.journal_album_screen.visible:
                print("[UI_REPAIR] FAIL Journal did not open")
                failures += 1
            elif hud.journal_album_screen.has_method("close_album"):
                hud.journal_album_screen.close_album()
        else:
            if hud.coming_soon_overlay == null or not hud.coming_soon_overlay.visible:
                print("[UI_REPAIR] FAIL management screen did not open: ", menu_id)
                failures += 1
            else:
                var title_text := hud.coming_soon_title.text
                if title_text.is_empty():
                    print("[UI_REPAIR] FAIL management screen has no title: ", menu_id)
                    failures += 1
                if menu_id == "supplies":
                    var purchase_btn := hud.find_child("ManagementAction_buy_detergent", true, false) as BaseButton
                    if purchase_btn == null:
                        print("[UI_REPAIR] FAIL detergent purchase button missing")
                        failures += 1
                    else:
                        var before_coins := int(gs.get("coins")) if gs != null else 0
                        var before_stock := int(gs.call("get_supply_count", "detergent")) if gs != null else 0
                        purchase_btn.pressed.emit()
                        await process_frame
                        await process_frame
                        var after_coins := int(gs.get("coins")) if gs != null else before_coins
                        var after_stock := int(gs.call("get_supply_count", "detergent")) if gs != null else before_stock
                        if after_coins != before_coins - 8 or after_stock != before_stock + 5:
                            print("[UI_REPAIR] FAIL detergent purchase transaction")
                            failures += 1
                hud.hide_coming_soon()

    # All five bottom station shortcuts must reach the actual main handler.
    var shortcut_ids := ["basket", "washer", "iron", "towels", "parcel"]
    for shortcut_id in shortcut_ids:
        var btn := _button(hud, "ActionBtn_" + shortcut_id)
        if btn == null:
            print("[UI_REPAIR] FAIL bottom shortcut missing: ", shortcut_id)
            failures += 1
            continue
        btn.pressed.emit()
        await process_frame
        if hud.status_banner_label == null or not hud.status_banner_label.text.contains("Moving"):
            print("[UI_REPAIR] FAIL shortcut did not issue a movement/status action: ", shortcut_id,
                " status=", hud.status_banner_label.text if hud.status_banner_label != null else "<missing>")
            failures += 1

    # Mobile controls must be present and connected to the actual helper.
    if hud.virtual_joystick == null or hud.interact_button == null:
        print("[UI_REPAIR] FAIL mobile controls missing")
        failures += 1
    else:
        if hud.virtual_joystick.output_vector != Vector2.ZERO:
            print("[UI_REPAIR] NOTE joystick not neutral at test end")

    # Shop Open/Close actual button (last because closing the day shows results).
    if hud.open_shop_button == null:
        print("[UI_REPAIR] FAIL Open Shop button missing")
        failures += 1
    else:
        hud.hide_coming_soon()
        hud.open_shop_button.pressed.emit()
        await process_frame
        if gs == null or not bool(gs.get("shop_is_open")):
            print("[UI_REPAIR] FAIL Open Shop did not update GameState")
            failures += 1
        hud.open_shop_button.pressed.emit()
        await process_frame
        if gs != null and bool(gs.get("shop_is_open")):
            print("[UI_REPAIR] FAIL Close Shop did not update GameState")
            failures += 1

    print("[UI_REPAIR] FAILURES=%d" % failures)
    main_node.queue_free()
    await process_frame
    if sm != null and not original_save_path.is_empty():
        sm.set("save_path", original_save_path)
    for suffix in ["", ".backup.json", ".tmp"]:
        var test_path := qa_save_path + suffix
        var absolute := ProjectSettings.globalize_path(test_path)
        if FileAccess.file_exists(test_path):
            DirAccess.remove_absolute(absolute)
    quit(0 if failures == 0 else 1)
