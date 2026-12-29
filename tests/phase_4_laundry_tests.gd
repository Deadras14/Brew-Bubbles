extends SceneTree

## Phase 4 Automated Test 2: Full Laundry Workflow & Atomic Station Reservations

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

    var o1 := om.create_laundry_order("c1", "Lola Nena", "everyday_clothes")
    var o2 := om.create_laundry_order("c2", "Jules", "towels")
    om.accept_order(o1)
    om.accept_order(o2)

    # 1. Assign specific washer_0 to o1; prevent o2 from claiming washer_0
    var w1 := om.assign_washer(o1, "washer_0")
    var w2_conflict := om.assign_washer(o2, "washer_0")
    var w2_ok := om.assign_washer(o2, "washer_1")
    if not w1 or w2_conflict or not w2_ok:
        print("[LAUNDRY_TEST] FAIL washer reservation guard")
        failures += 1

    # 2. Cannot move to dryer before wash completes
    if om.transfer_to_dryer(o1):
        print("[LAUNDRY_TEST] FAIL early dryer transfer")
        failures += 1

    # 3. Finish washing both; prevent dryer_0 double assignment
    om.step_simulation(7.0)
    var d1 := om.transfer_to_dryer(o1, "dryer_0")
    var d2_conflict := om.transfer_to_dryer(o2, "dryer_0")
    var d2_ok := om.transfer_to_dryer(o2, "dryer_1")
    if not d1 or d2_conflict or not d2_ok:
        print("[LAUNDRY_TEST] FAIL dryer reservation guard")
        failures += 1

    # 4. Finish drying -> fold -> handover -> serve
    om.step_simulation(7.0)
    var f1 := om.transfer_to_folding(o1)
    om.step_simulation(3.0)
    var served := om.serve_order(o1)
    if not f1 or not served or gs.coins != start_coins + 30:
        print("[LAUNDRY_TEST] FAIL fold/serve reward=%d" % (gs.coins - start_coins))
        failures += 1

    # 5. Finish o2 and verify all stations are free
    om.transfer_to_folding(o2)
    om.finish_folding_now(o2)
    om.serve_order(o2)
    var w_sum := om.get_station_summary("washer")
    var d_sum := om.get_station_summary("dryer")
    var f_sum := om.get_station_summary("folding")
    if w_sum["busy"] != 0 or d_sum["busy"] != 0 or f_sum["busy"] != 0:
        print("[LAUNDRY_TEST] FAIL stations not released")
        failures += 1

    om.queue_free()
    print("[LAUNDRY_TEST] coins_earned=%d TOTAL_FAILURES=%d" % [gs.coins - start_coins, failures])
    quit(0 if failures == 0 else 1)
