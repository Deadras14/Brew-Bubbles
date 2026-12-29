extends SceneTree

## Phase 4 Automated Test 4: Combined Combo Service, Day 1-5 Flow, Pause/Resume & Save/Load Recovery

func _init() -> void:
    call_deferred("_run")

func _ensure_autoloads() -> Array:
    var gs: Node = root.get_node_or_null("GameState")
    if gs == null:
        gs = load("res://scripts/systems/game_state.gd").new()
        gs.name = "GameState"
        root.add_child(gs)
    var sm: Node = root.get_node_or_null("SaveManager")
    if sm == null:
        sm = load("res://scripts/systems/save_manager.gd").new()
        sm.name = "SaveManager"
        root.add_child(sm)
    return [gs, sm]

func _run() -> void:
    var failures := 0
    var autoloads := _ensure_autoloads()
    var gs: Node = autoloads[0]
    var sm: Node = autoloads[1]
    gs.reset_to_defaults()
    var start_coins: int = gs.coins

    var om := OrderManager.new()
    var dc := DayController.new()
    root.add_child(om)
    root.add_child(dc)
    await process_frame

    # 1. Combined Laundry + Coffee customer: serve coffee while laundry washes -> combo bonus ONCE
    var combo_flags := {"count": 0, "resolved": false}
    om.combo_bonus_awarded.connect(func(_n: String, _b: int) -> void:
        combo_flags["count"] += 1
    )
    om.customer_all_orders_resolved.connect(func(cid: String, happy: bool) -> void:
        if cid == "cust_combo" and happy:
            combo_flags["resolved"] = true
    )

    var pair := om.create_combined_orders("cust_combo", "Tala", "everyday_clothes", "brewed_coffee")
    var laundry := pair[0]
    var coffee := pair[1]
    om.accept_order(laundry)
    om.accept_order(coffee)
    om.assign_washer(laundry)
    om.start_coffee_brew(coffee)
    om.step_simulation(3.5) # Coffee done while laundry still washing!
    om.serve_order(coffee)

    if not om.has_active_orders_for_customer("cust_combo") or combo_flags["count"] != 0 or combo_flags["resolved"]:
        print("[DAY_TEST] FAIL premature combo or customer exit")
        failures += 1

    om.step_simulation(2.0)
    om.transfer_to_dryer(laundry)
    om.step_simulation(5.0)
    om.transfer_to_folding(laundry)
    om.finish_folding_now(laundry)
    om.serve_order(laundry)

    var expected_coins := start_coins + 20 + 30 + GameBalance.COMBO_BONUS_COINS
    if combo_flags["count"] != 1 or not combo_flags["resolved"] or gs.coins != expected_coins:
        print("[DAY_TEST] FAIL combo count=%d resolved=%s coins=%d expected=%d" % [
            combo_flags["count"], str(combo_flags["resolved"]), gs.coins, expected_coins
        ])
        failures += 1

    # 2. Day 1-5 configs + pause/resume + day end
    for d in range(1, 6):
        var cfg := GameBalance.get_day_config(d)
        if int(cfg["day"]) != d:
            failures += 1
    var test_save := "/tmp/sampay_kape_phase4_test_save.json"
    sm.save_path = test_save
    dc.day_duration_override = 10.0
    dc.prepare_day(1)
    dc.start_day()
    dc.step_day(4.0)
    dc.set_paused(true)
    dc.step_day(5.0)
    if absf(dc.elapsed_seconds - 4.0) > 0.01:
        print("[DAY_TEST] FAIL day timer moved while paused")
        failures += 1
    dc.set_paused(false)
    dc.step_day(7.0)
    if dc.day_running:
        print("[DAY_TEST] FAIL day did not end at duration")
        failures += 1

    # 3. Save/Load + Corrupted Save Recovery + Legacy v0 Migration
    var test_backup: String = sm.get_backup_path(test_save)
    DirAccess.remove_absolute(test_save)
    DirAccess.remove_absolute(test_backup)
    gs.coins = 777
    gs.current_day = 3
    gs.mark_tutorial_completed("day1_laundry")
    var saved: bool = sm.save_game(test_save)
    gs.reset_to_defaults()
    var loaded: bool = sm.load_game(test_save)
    if not saved or not loaded or gs.coins != 777 or gs.current_day != 3 or not gs.is_tutorial_completed("day1_laundry"):
        print("[DAY_TEST] FAIL save/load persistence")
        failures += 1

    DirAccess.remove_absolute(test_backup)
    var f_bad := FileAccess.open(test_save, FileAccess.WRITE)
    f_bad.store_string("{corrupted json!!!")
    f_bad.close()
    var bad_load: bool = sm.load_game(test_save)
    if bad_load or gs.coins != GameBalance.STARTING_COINS or gs.current_day != 1:
        print("[DAY_TEST] FAIL corrupted save recovery")
        failures += 1

    var f_v0 := FileAccess.open(test_save, FileAccess.WRITE)
    f_v0.store_string("{\"day\": 4, \"coins\": 510, \"shop_name\": \"Sampay & Kape\"}")
    f_v0.close()
    var v0_load: bool = sm.load_game(test_save)
    if not v0_load or gs.current_day != 4 or gs.coins != 510:
        print("[DAY_TEST] FAIL v0 save migration")
        failures += 1

    DirAccess.remove_absolute(test_save)
    DirAccess.remove_absolute(test_backup)

    om.queue_free()
    dc.queue_free()
    print("[DAY_TEST] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
