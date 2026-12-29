extends SceneTree

## Phase 5 Automated Test Suite: Audio, Settings, Haptics, Station VFX, Coin/Combo Deduplication & Interactive Tutorial

func _init() -> void:
    call_deferred("_run")

func _ensure_autoloads() -> Dictionary:
    var out := {}
    var defs := {
        "GameState": "res://scripts/systems/game_state.gd",
        "SaveManager": "res://scripts/systems/save_manager.gd",
        "SettingsManager": "res://scripts/systems/settings_manager.gd",
        "AudioManager": "res://scripts/audio/audio_manager.gd",
    }
    for k in defs:
        var n: Node = root.get_node_or_null(k)
        if n == null:
            n = load(defs[k]).new()
            n.name = k
            root.add_child(n)
        out[k] = n
    return out

func _run() -> void:
    var failures := 0
    var al := _ensure_autoloads()
    var gs: Node = al["GameState"]
    var sm: Node = al["SettingsManager"]
    var am: Node = al["AudioManager"]
    gs.reset_to_defaults()

    # 1. Verify audio buses & WAV assets
    for bus_name in ["Master", "Music", "SFX", "UI"]:
        if AudioServer.get_bus_index(bus_name) == -1:
            print("[P5_TEST] FAIL missing audio bus: ", bus_name)
            failures += 1
    if not ResourceLoader.exists("res://assets/audio/music/shop_daytime_loop.wav"):
        print("[P5_TEST] FAIL missing shop_daytime_loop.wav")
        failures += 1
    var bad_sfx: bool = am.play_event("nonexistent_event_xyz")
    if bad_sfx:
        print("[P5_TEST] FAIL nonexistent audio event returned true")
        failures += 1

    # 2. Settings persistence round-trip
    var test_settings_path := "/tmp/sampay_kape_p5_settings.json"
    sm.master_volume = 0.65
    sm.music_volume = 0.35
    sm.reduced_motion = true
    sm.reduced_particles = true
    sm.vibration_enabled = false
    sm.save_settings(test_settings_path)
    sm.reduced_motion = false
    sm.reduced_particles = false
    sm.master_volume = 1.0
    var loaded_ok: bool = sm.load_settings(test_settings_path)
    if not loaded_ok or not sm.reduced_motion or not sm.reduced_particles or absf(sm.master_volume - 0.65) > 0.01:
        print("[P5_TEST] FAIL settings persistence")
        failures += 1

    # 3. Haptics safe no-op on desktop & when disabled
    if HapticsManager.tap_light(self):
        print("[P5_TEST] FAIL haptics should no-op on desktop/disabled")
        failures += 1

    # 4. FeedbackManager station VFX lifecycle (starts on wash, stops on complete/cancel, never alters coins)
    var main_packed := load("res://scenes/main.tscn") as PackedScene
    var main_inst := main_packed.instantiate()
    root.add_child(main_inst)
    await process_frame

    var om: OrderManager = main_inst.get_node("OrderManager")
    var fm: FeedbackManager = main_inst.get_node("FeedbackManager")
    var hud: ShopHUD = main_inst.get_node("ShopHUD")

    var coins_before: int = gs.coins
    var o1 := om.create_laundry_order("c1", "Mina", "everyday_clothes")
    om.accept_order(o1)
    om.assign_washer(o1, "washer_0")
    await process_frame
    var active_during_wash := fm.get_active_emitter_count()
    om.cancel_order(o1, "test_cancel")
    await process_frame
    var active_after_cancel := fm.get_active_emitter_count()
    if active_during_wash != 1 or active_after_cancel != 0 or gs.coins != coins_before:
        print("[P5_TEST] FAIL washer VFX lifecycle during=%d after=%d" % [active_during_wash, active_after_cancel])
        failures += 1

    # 5. Coffee steam emitter starts on brew and clears on serve
    var o2 := om.create_coffee_order("c2", "Ren", "brewed_coffee")
    om.accept_order(o2)
    om.start_coffee_brew(o2)
    await process_frame
    var active_during_brew := fm.get_active_emitter_count()
    om.step_simulation(4.0)
    await process_frame
    var active_after_brew := fm.get_active_emitter_count()
    om.serve_order(o2)
    if active_during_brew != 1 or active_after_brew != 0:
        print("[P5_TEST] FAIL coffee VFX lifecycle during=%d after=%d" % [active_during_brew, active_after_brew])
        failures += 1

    # 6. Event-driven TutorialOverlay replay & auto-advance
    hud.tutorial_overlay.show_tutorial_if_needed("day1_laundry", true)
    var tut_vis := hud.tutorial_overlay.visible
    hud.tutorial_overlay._on_next_pressed() # move to step 1 (waits for order_created)
    var o3 := om.create_laundry_order("c3", "Tala", "everyday_clothes")
    await process_frame
    var advanced_on_event := (hud.tutorial_overlay._step_idx == 2)
    hud.tutorial_overlay._finish_tutorial()
    if not tut_vis or not advanced_on_event or hud.tutorial_overlay.visible:
        print("[P5_TEST] FAIL interactive tutorial vis=%s adv=%s" % [str(tut_vis), str(advanced_on_event)])
        failures += 1

    om.cancel_order(o3, "cleanup")
    main_inst.queue_free()
    print("[P5_TEST] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
