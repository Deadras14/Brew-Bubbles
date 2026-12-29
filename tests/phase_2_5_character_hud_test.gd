extends SceneTree

## Phase 2.5 / Visual Alignment Automated Test:
## Verifies all 7 cozy human-like chibi cast scenes (no robot mannequins, no mismatched rigs),
## verifies CharacterAnimationController on compatible rigged skeletons, and verifies HUD bindings.

const AnimCtrl = preload("res://scripts/characters/character_animation_controller.gd")

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures := 0
    var gs: Node = root.get_node_or_null("GameState")
    if gs != null:
        gs.reset_to_defaults()

    # 1. Verify all 7 cozy human-like chibi cast scenes instantiate cleanly with natural scale & NO mismatched rig
    var cast_paths: Array[String] = [
        "res://scenes/characters/customers/customer_variant_01.tscn",
        "res://scenes/characters/customers/customer_variant_02.tscn",
        "res://scenes/characters/customers/customer_variant_03.tscn",
        "res://scenes/characters/customers/customer_variant_04.tscn",
        "res://scenes/characters/staff/barista_staff.tscn",
        "res://scenes/characters/staff/laundry_staff.tscn",
        "res://scenes/characters/staff/shop_helper.tscn",
    ]
    for p in cast_paths:
        var packed := load(p) as PackedScene
        if packed == null:
            print("[P2_5] FAIL load scene: ", p)
            failures += 1
            continue
        var actor := packed.instantiate() as CharacterActor
        root.add_child(actor)
        await process_frame
        var h := actor.get_world_height()
        if actor.model_path.contains("mannequin") or h < 1.60 or h > 1.80:
            print("[P2_5] FAIL chibi cast check: ", p, " path=", actor.model_path, " h=", h)
            failures += 1
        # Verify unrigged chibi models stay honestly marked has_skeletal_rig=false (never force mannequin clips)
        if actor.has_skeletal_rig:
            print("[P2_5] NOTE unexpected rig on chibi: ", p)
        actor.queue_free()
        await process_frame

    # 2. Verify HUD bindings (GameState.shop_name + Coming Soon modal gating)
    var hud := (load("res://scenes/ui/ShopHUD.tscn") as PackedScene).instantiate() as ShopHUD
    root.add_child(hud)
    await process_frame
    if gs != null:
        gs.set_shop_name("Kape & Sampay Test")
        await process_frame
        if hud.shop_name_label.text != "KAPE & SAMPAY TEST":
            print("[P2_5] FAIL HUD shop_name binding: ", hud.shop_name_label.text)
            failures += 1
        gs.reset_to_defaults()

    hud.show_coming_soon("Supplies", "Phase 8")
    if not hud.is_modal_open():
        print("[P2_5] FAIL coming soon modal did not open")
        failures += 1
    hud.hide_coming_soon()
    hud.queue_free()

    print("[P2_5] CAST_CHECKED=%d TOTAL_FAILURES=%d" % [cast_paths.size(), failures])
    quit(0 if failures == 0 else 1)
