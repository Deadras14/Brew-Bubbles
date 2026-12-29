extends SceneTree

## Phase 3 Automated Test 2: Customer Entry, Queueing, Seating, Waiting & Exit
## Run with: godot --headless --path . --script res://tests/phase_3_customer_flow_test.gd

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures := 0
    var main_packed := load("res://scenes/main.tscn") as PackedScene
    var main_inst := main_packed.instantiate()
    root.add_child(main_inst)
    for _i in range(15):
        await physics_frame

    var visit_mgr: CustomerVisitManager = main_inst.get_node("CustomerVisitManager")

    # 1. Shop closed prevents automatic demo arrivals
    var closed_ok := visit_mgr.active_customers.is_empty()
    print("[FLOW_TEST] Shop closed active_customers=%d -> %s" % [visit_mgr.active_customers.size(), "PASS" if closed_ok else "FAIL"])
    if not closed_ok:
        failures += 1

    # 2. Spawn 3 customers and verify unique queue slots (no stacking)
    var spawned := visit_mgr.spawn_queue_batch(3)
    var unique_slots: Dictionary = {}
    for c in visit_mgr.active_customers:
        unique_slots[c.queue_slot_index] = true
    var slots_ok := (spawned == 3 and unique_slots.size() == 3)
    print("[FLOW_TEST] Spawned=%d unique_queue_slots=%d -> %s" % [spawned, unique_slots.size(), "PASS" if slots_ok else "FAIL"])
    if not slots_ok:
        failures += 1

    # 3. Walk to queue slots and check physical separation
    for _f in range(220):
        await physics_frame
    var min_sep := 99.0
    for i in range(visit_mgr.active_customers.size()):
        for j in range(i + 1, visit_mgr.active_customers.size()):
            var a := visit_mgr.active_customers[i]
            var b := visit_mgr.active_customers[j]
            if is_instance_valid(a) and is_instance_valid(b):
                min_sep = minf(min_sep, a.global_position.distance_to(b.global_position))
    var sep_ok := min_sep >= 0.70
    print("[FLOW_TEST] Min customer separation=%.2fm -> %s" % [min_sep, "PASS" if sep_ok else "FAIL"])
    if not sep_ok:
        failures += 1

    # 4. Advance visits so customers reserve unique seats and at least 1 completes full exit & cleanup
    for _round in range(5):
        visit_mgr.advance_waiting_customers()
        for _f in range(180):
            await physics_frame
            if visit_mgr.completed_visits_count >= 1:
                break
        if visit_mgr.completed_visits_count >= 1:
            break
    var exit_ok := visit_mgr.completed_visits_count >= 1
    print("[FLOW_TEST] Completed visits=%d -> %s" % [visit_mgr.completed_visits_count, "PASS" if exit_ok else "FAIL"])
    if not exit_ok:
        failures += 1

    # 5. Clear & verify zero stale reservations
    visit_mgr.clear_all_customers()
    var clean_ok := (visit_mgr.active_customers.is_empty() and visit_mgr.get_queue_count() == 0 and visit_mgr.get_seated_count() == 0)
    print("[FLOW_TEST] Cleanup queue=%d seat=%d active=%d -> %s" % [
        visit_mgr.get_queue_count(), visit_mgr.get_seated_count(), visit_mgr.active_customers.size(), "PASS" if clean_ok else "FAIL"
    ])
    if not clean_ok:
        failures += 1

    main_inst.queue_free()
    print("[FLOW_TEST] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
