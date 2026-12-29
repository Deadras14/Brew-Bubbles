extends SceneTree

## Phase 3 Automated Test 1: NavigationMesh & PlayerHelper Station Movement
## Run with: godot --headless --path . --script res://tests/phase_3_navigation_test.gd

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures := 0
    var main_packed := load("res://scenes/main.tscn") as PackedScene
    var main_inst := main_packed.instantiate()
    root.add_child(main_inst)
    for _i in range(4):
        await physics_frame

    var nav: ShopNavigation = main_inst.get_node("ShopNavigation")
    var helper: PlayerHelper = main_inst.get("player_helper")

    # 1. NavMesh baked cleanly
    var nav_ok := nav.baked_polygon_count > 0
    print("[NAV_TEST] NavMesh polygons=%d -> %s" % [nav.baked_polygon_count, "PASS" if nav_ok else "FAIL"])
    if not nav_ok:
        failures += 1

    # 2. Helper reaches washer, folding table, and coffee counter
    var completed_ids: Array[String] = []
    helper.station_interaction_completed.connect(func(st_id: String) -> void:
        completed_ids.append(st_id)
    )

    for target_pt in [
        Vector3(0.0, 0.0, -3.65),   # washers_row
        Vector3(0.0, 0.0, 0.10),    # central_folding
        Vector3(-4.20, 0.0, 2.55),  # coffee_counter
    ]:
        var st := nav.find_station_at(target_pt)
        var before_count := completed_ids.size()
        helper.command_move_to(target_pt, st)
        for _f in range(360):
            await physics_frame
            if completed_ids.size() > before_count:
                break
        var reached := completed_ids.size() > before_count
        print("[NAV_TEST] Station %s reached=%s pos=%s -> %s" % [
            st.get("id", "?"), str(reached), str(helper.global_position.snapped(Vector3(0.01, 0.01, 0.01))), "PASS" if reached else "FAIL"
        ])
        if not reached:
            failures += 1

    # 3. Mid-move retargeting without teleporting
    var before_pos := helper.global_position
    helper.command_move_to(Vector3(4.35, 0.0, 2.55), nav.find_station_at(Vector3(4.35, 0.0, 2.55)))
    for _f in range(25):
        await physics_frame
    var mid_pos := helper.global_position
    helper.command_move_to(Vector3(0.0, 0.0, -3.65), nav.find_station_at(Vector3(0.0, 0.0, -3.65)))
    await physics_frame
    var after_retarget_jump := mid_pos.distance_to(helper.global_position)
    var retarget_ok := (after_retarget_jump < 0.5 and mid_pos.distance_to(before_pos) > 0.2)
    print("[NAV_TEST] Mid-move retarget jump=%.3fm -> %s" % [after_retarget_jump, "PASS" if retarget_ok else "FAIL"])
    if not retarget_ok:
        failures += 1

    # 4. Unreachable out-of-bounds target handled safely
    var flags := {"unreachable": false}
    helper.target_unreachable.connect(func(_p: Vector3) -> void:
        flags["unreachable"] = true
    )
    helper.command_move_to(Vector3(25.0, 0.0, 25.0))
    await physics_frame
    print("[NAV_TEST] Unreachable target handled=%s -> %s" % [str(flags["unreachable"]), "PASS" if flags["unreachable"] else "FAIL"])
    if not flags["unreachable"]:
        failures += 1

    main_inst.queue_free()
    print("[NAV_TEST] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
