extends SceneTree

## Phase 4 Automated Test 3: Coffee Workflow, Duplicate Brew Prevention & Topping Validation

func _init() -> void:
    call_deferred("_run")

func _ensure_game_state() -> Node:
    var gs: Node = root.get_node_or_null("GameState")
    if gs == null:
        gs = load("res://scripts/systems/game_state.gd").new()
        gs.name = "GameState"
        root.add_child(gs)
    return gs

func _run() -> void:
    var failures := 0
    var gs := _ensure_game_state()
    gs.reset_to_defaults()
    var start_coins: int = gs.coins

    var om := OrderManager.new()
    root.add_child(om)
    await process_frame

    var o1 := om.create_coffee_order("c1", "Mina", "milk_coffee")
    var o2 := om.create_coffee_order("c2", "Iko", "iced_coffee")
    om.accept_order(o1)
    om.accept_order(o2)

    # 1. Start o1 brew; prevent o2 from claiming the same single espresso machine
    var b1 := om.start_coffee_brew(o1)
    var b2_blocked := om.start_coffee_brew(o2)
    if not b1 or b2_blocked:
        print("[COFFEE_TEST] FAIL duplicate brew guard")
        failures += 1

    # 2. Finish o1 brew -> moves to ADD_TOPPING (milk required)
    om.step_simulation(4.0)
    if o1.coffee_step != OrderData.CoffeeStep.ADD_TOPPING:
        print("[COFFEE_TEST] FAIL expected ADD_TOPPING step")
        failures += 1

    # 3. Wrong topping (ice) gives gentle rejection without destroying order
    var wrong_top := om.apply_coffee_topping(o1, "ice")
    if wrong_top or o1.is_terminal():
        print("[COFFEE_TEST] FAIL wrong topping destroyed order or succeeded")
        failures += 1

    # 4. Correct topping (milk) -> READY_FOR_HANDOVER -> serve
    var right_top := om.apply_coffee_topping(o1, "milk")
    var served := om.serve_order(o1)
    var esp := om.get_station_summary("espresso")
    if not right_top or not served or gs.coins != start_coins + 26 or esp["busy"] != 0:
        print("[COFFEE_TEST] FAIL milk_coffee serve or release")
        failures += 1

    # 5. Now o2 can brew cleanly -> add ice -> serve
    var b2_ok := om.start_coffee_brew(o2)
    om.step_simulation(4.5)
    var ice_ok := om.apply_coffee_topping(o2, "ice")
    var s2 := om.serve_order(o2)
    if not b2_ok or not ice_ok or not s2 or gs.coins != start_coins + 56:
        print("[COFFEE_TEST] FAIL iced_coffee flow")
        failures += 1

    om.queue_free()
    print("[COFFEE_TEST] coins_earned=%d TOTAL_FAILURES=%d" % [gs.coins - start_coins, failures])
    quit(0 if failures == 0 else 1)
