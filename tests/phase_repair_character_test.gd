extends SceneTree

## Character repair regression test.
## Run from a duplicate/test copy of the project:
## godot --headless --path . --script res://tests/phase_repair_character_test.gd

const CAST_SCENES: Array[String] = [
    "res://scenes/characters/PlayerHelper.tscn",
    "res://scenes/characters/customers/customer_variant_01.tscn",
    "res://scenes/characters/customers/customer_variant_02.tscn",
    "res://scenes/characters/customers/customer_variant_03.tscn",
    "res://scenes/characters/customers/customer_variant_04.tscn",
    "res://scenes/characters/staff/barista_staff.tscn",
    "res://scenes/characters/staff/laundry_staff.tscn",
    "res://scenes/characters/staff/shop_helper.tscn",
]

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures := 0
    var checked := 0

    for scene_path in CAST_SCENES:
        var packed := load(scene_path) as PackedScene
        if packed == null:
            print("[CHAR_REPAIR] FAIL scene load: ", scene_path)
            failures += 1
            continue

        var actor := packed.instantiate() as CharacterActor
        if actor == null:
            print("[CHAR_REPAIR] FAIL not a CharacterActor: ", scene_path)
            failures += 1
            continue

        root.add_child(actor)
        for _i in range(3):
            await process_frame

        checked += 1
        if actor.model_pivot == null:
            print("[CHAR_REPAIR] FAIL missing ModelPivot: ", scene_path)
            failures += 1
            actor.queue_free()
            await process_frame
            continue

        var loaded_model := actor.get("_loaded_model") as Node3D
        if loaded_model == null:
            print("[CHAR_REPAIR] FAIL model not loaded: ", scene_path)
            failures += 1
        else:
            # The chibi models store their single face on local -Z.
            # The visual child must be rotated 180 degrees to align with the
            # actor controller's +Z forward direction.
            var face_forward := loaded_model.transform.basis * Vector3(0.0, 0.0, -1.0)
            if face_forward.dot(Vector3(0.0, 0.0, 1.0)) < 0.95:
                print("[CHAR_REPAIR] FAIL face forward axis: ", scene_path, " axis=", face_forward)
                failures += 1
            var measured_height := actor.get_world_height()
            if absf(measured_height - actor.target_height) > 0.04:
                print("[CHAR_REPAIR] FAIL character scale/height: ", scene_path,
                    " measured=", measured_height, " target=", actor.target_height)
                failures += 1

            var model_children := 0
            for child in actor.model_pivot.get_children():
                if child is Node3D and child != actor.get("_carry_anchor"):
                    model_children += 1
            if model_children != 1:
                print("[CHAR_REPAIR] FAIL expected one visual model, found ", model_children, " in ", scene_path)
                failures += 1

            var original_path := actor.model_path
            actor.set_character(original_path, actor.display_name, actor.target_height, actor.show_name_label, actor.outfit_tint)
            await process_frame
            model_children = 0
            for child in actor.model_pivot.get_children():
                if child is Node3D and child != actor.get("_carry_anchor"):
                    model_children += 1
            if model_children != 1:
                print("[CHAR_REPAIR] FAIL model replacement left duplicate visuals: ", scene_path)
                failures += 1

            if not actor.has_skeletal_rig:
                var pivots: Array = actor.get("_limb_pivots")
                if pivots.size() < 4:
                    print("[CHAR_REPAIR] FAIL expected bilateral procedural limb pivots, found ", pivots.size(), " in ", scene_path)
                    failures += 1
                else:
                    var before_angles: Array[float] = []
                    for entry in pivots:
                        var pivot := entry.get("pivot") as Node3D
                        before_angles.append(pivot.rotation.x if pivot != null else 0.0)
                    actor.set_anim_state(CharacterActor.AnimState.WALK)
                    await create_timer(0.25).timeout
                    var moved_limb := false
                    for i in range(pivots.size()):
                        var pivot := pivots[i].get("pivot") as Node3D
                        if pivot != null and absf(pivot.rotation.x - before_angles[i]) > 0.04:
                            moved_limb = true
                    if not moved_limb:
                        print("[CHAR_REPAIR] FAIL walk state did not animate any limb: ", scene_path)
                        failures += 1
                    if absf(actor.model_pivot.rotation.x) > 0.02 or absf(actor.model_pivot.rotation.z) > 0.02:
                        print("[CHAR_REPAIR] FAIL body is pitching/rolling during walk: ", scene_path)
                        failures += 1
                    if absf(actor.model_pivot.position.y) > 0.02:
                        print("[CHAR_REPAIR] FAIL body is hopping during walk: ", scene_path,
                            " y=", actor.model_pivot.position.y)
                        failures += 1

        actor.queue_free()
        await process_frame

    # Regression: a customer with active order ownership must not be removed
    # by the generic Phase 3 visit patience timer.
    var customer_scene := load("res://scenes/characters/customers/CustomerMina.tscn") as PackedScene
    if customer_scene != null:
        var customer := customer_scene.instantiate() as CustomerActor
        root.add_child(customer)
        await process_frame
        customer.visit_state = CustomerActor.VisitState.WAITING_SEATED
        customer.set_order_driven_mode(true)
        customer.set("_patience_elapsed", 29.9)
        for _i in range(20):
            await physics_frame
        if customer.visit_state != CustomerActor.VisitState.WAITING_SEATED or not customer.order_driven_mode:
            print("[CHAR_REPAIR] FAIL active-order customer left due to generic visit patience")
            failures += 1
        customer.queue_free()
        await process_frame
    else:
        print("[CHAR_REPAIR] FAIL CustomerMina scene missing")
        failures += 1

    print("[CHAR_REPAIR] CHARACTERS_CHECKED=%d FAILURES=%d" % [checked, failures])
    quit(0 if failures == 0 else 1)
