extends SceneTree

## Phase 3 Automated Test 3: Character Scale, Floor Alignment & Wall Bounds
## Run with: godot --headless --path . --script res://tests/phase_3_collision_test.gd

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures := 0
    var main_packed := load("res://scenes/main.tscn") as PackedScene
    var main_inst := main_packed.instantiate()
    root.add_child(main_inst)
    for _i in range(4):
        await physics_frame

    var visit_mgr: CustomerVisitManager = main_inst.get_node("CustomerVisitManager")
    visit_mgr.spawn_queue_batch(3)
    for _i in range(60):
        await physics_frame

    var chars_root: Node3D = main_inst.get_node("Characters")
    var checked := 0
    for child in chars_root.get_children():
        if child is CharacterActor:
            var actor := child as CharacterActor
            checked += 1
            var aabb := _compute_world_aabb(actor.model_pivot)
            var inside_x := absf(actor.global_position.x) <= ShopNavigation.SHOP_HALF_W
            var inside_z := actor.global_position.z >= ShopNavigation.SHOP_MIN_Z and actor.global_position.z <= ShopNavigation.SHOP_MAX_Z
            var floor_ok := absf(aabb.position.y) <= 0.12
            var scale_ok := aabb.size.y >= 1.30 and aabb.size.y <= 1.80
            var ok := inside_x and inside_z and floor_ok and scale_ok
            print("[COL_TEST] %s | h=%.2fm floor_y=%.3fm inside=%s -> %s" % [
                actor.display_name, aabb.size.y, aabb.position.y, str(inside_x and inside_z), "PASS" if ok else "FAIL"
            ])
            if not ok:
                failures += 1

    main_inst.queue_free()
    print("[COL_TEST] CHECKED=%d TOTAL_FAILURES=%d" % [checked, failures])
    quit(0 if failures == 0 else 1)

func _compute_world_aabb(node: Node3D) -> AABB:
    var result := AABB()
    var has_any := false
    for mi in _find_meshes(node):
        var t := mi.global_transform * mi.get_aabb()
        if not has_any:
            result = t
            has_any = true
        else:
            result = result.merge(t)
    return result

func _find_meshes(node: Node) -> Array[MeshInstance3D]:
    var out: Array[MeshInstance3D] = []
    if node is MeshInstance3D:
        out.append(node)
    for c in node.get_children():
        out.append_array(_find_meshes(c))
    return out
