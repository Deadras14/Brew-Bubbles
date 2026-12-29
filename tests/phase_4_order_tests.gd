extends SceneTree

## Phase 4 Automated Test 1: Order Validation, State Guards & Duplicate Reward Protection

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
    gs.reset_to_defaults()
    var start_coins: int = gs.coins

    var om := OrderManager.new()
    root.add_child(om)
    await process_frame

    # 1. Accept new order; reject double accept
    var o1 := om.create_laundry_order("c1", "Mina", "everyday_clothes")
    var acc1 := om.accept_order(o1)
    var acc2 := om.accept_order(o1)
    if not acc1 or acc2:
        print("[ORDER_TEST] FAIL accept guard")
        failures += 1

    # 2. Cannot serve an unready order
    var early_serve := om.serve_order(o1)
    if early_serve or gs.coins != start_coins:
        print("[ORDER_TEST] FAIL early serve guard")
        failures += 1

    # 3. Cancelled order cannot award coins and releases station
    om.assign_washer(o1)
    var cancelled := om.cancel_order(o1, "test_cancel")
    var serve_after_cancel := om.serve_order(o1)
    var washers := om.get_station_summary("washer")
    if not cancelled or serve_after_cancel or gs.coins != start_coins or washers["busy"] != 0:
        print("[ORDER_TEST] FAIL cancel guard or station release")
        failures += 1

    # 4. Served order cannot be rewarded twice
    var o2 := om.create_coffee_order("c2", "Ren", "brewed_coffee")
    om.accept_order(o2)
    om.start_coffee_brew(o2)
    om.step_simulation(5.0)
    var s1 := om.serve_order(o2)
    var coins_after_s1: int = gs.coins
    var s2 := om.serve_order(o2)
    var dup_pay: bool = gs.award_order_payment(o2.order_id, "coffee", 20)
    if not s1 or s2 or dup_pay or gs.coins != coins_after_s1 or coins_after_s1 != start_coins + 20:
        print("[ORDER_TEST] FAIL duplicate reward guard")
        failures += 1

    # 5. Combo bonus cannot be granted twice
    var c1: bool = gs.award_combo_bonus("COMBO_TEST_1", GameBalance.COMBO_BONUS_COINS)
    var c2: bool = gs.award_combo_bonus("COMBO_TEST_1", GameBalance.COMBO_BONUS_COINS)
    if not c1 or c2:
        print("[ORDER_TEST] FAIL duplicate combo guard")
        failures += 1

    om.queue_free()
    print("[ORDER_TEST] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
