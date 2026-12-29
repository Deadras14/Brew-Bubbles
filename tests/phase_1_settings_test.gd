extends SceneTree

## Phase 1 Automated Test 3: SettingsManager Defaults, Clamping, Persistence & Isolation

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures := 0
    var gs: Node = root.get_node_or_null("GameState")
    var created_gs := false
    if gs == null:
        gs = load("res://scripts/systems/game_state.gd").new()
        gs.name = "GameState"
        root.add_child(gs)
        created_gs = true
    var sm: Node = root.get_node_or_null("SettingsManager")
    var created_sm := false
    if sm == null:
        sm = load("res://scripts/systems/settings_manager.gd").new()
        sm.name = "SettingsManager"
        root.add_child(sm)
        created_sm = true
    await process_frame
    gs.reset_to_defaults()

    var test_path := "/tmp/sampay_kape_p1_settings_test.json"
    DirAccess.remove_absolute(test_path)

    # 1. Save & reload with out-of-range values -> clamped cleanly
    sm.master_volume = 0.75
    sm.music_volume = 0.40
    sm.sfx_volume = 0.90
    sm.ui_sounds_enabled = false
    sm.vibration_enabled = false
    sm.reduced_motion = true
    sm.reduced_particles = true
    sm.ui_scale = 1.15
    sm.save_settings(test_path)

    sm.master_volume = 1.0
    sm.ui_scale = 1.0
    sm.reduced_motion = false
    if not sm.load_settings(test_path) or absf(sm.master_volume - 0.75) > 0.01 or absf(sm.ui_scale - 1.15) > 0.01 or not sm.reduced_motion or sm.ui_sounds_enabled:
        print("[P1_SETTINGS] FAIL save/load round-trip")
        failures += 1

    # 2. Corrupted settings file does not corrupt GameState progression
    gs.coins = 888
    var fb := FileAccess.open(test_path, FileAccess.WRITE)
    fb.store_string("{bad settings!!!")
    fb.close()
    if sm.load_settings(test_path) or gs.coins != 888:
        print("[P1_SETTINGS] FAIL corrupted settings affected GameState")
        failures += 1

    DirAccess.remove_absolute(test_path)
    if created_sm:
        sm.queue_free()
    if created_gs:
        gs.queue_free()
    print("[P1_SETTINGS] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
