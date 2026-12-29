extends SceneTree

## Phase 1 Automated Test 2: SaveManager Staged Write, Backup Recovery, Validation & Migration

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
    var sm: Node = root.get_node_or_null("SaveManager")
    var created_sm := false
    if sm == null:
        sm = load("res://scripts/systems/save_manager.gd").new()
        sm.name = "SaveManager"
        root.add_child(sm)
        created_sm = true
    await process_frame
    gs.reset_to_defaults()

    var primary := "/tmp/sampay_kape_p1_save_test.json"
    var backup: String = sm.get_backup_path(primary)
    DirAccess.remove_absolute(primary)
    DirAccess.remove_absolute(backup)

    # 1. No save present -> returns false, keeps defaults
    if sm.load_game(primary) or gs.current_day != 1:
        print("[P1_SAVE] FAIL no-save case")
        failures += 1

    # 2. Valid save #1 (creates primary), then valid save #2 (promotes #1 to backup)
    gs.current_day = 2
    gs.coins = 400
    gs.shop_name = "Kape Corner"
    gs.mark_tutorial_completed("day1_laundry")
    if not sm.save_game(primary):
        print("[P1_SAVE] FAIL save #1")
        failures += 1

    gs.current_day = 3
    gs.coins = 520
    if not sm.save_game(primary) or not FileAccess.file_exists(backup):
        print("[P1_SAVE] FAIL save #2 / backup creation")
        failures += 1

    # 3. Reload restores save #2 cleanly
    gs.reset_to_defaults()
    if not sm.load_game(primary) or gs.current_day != 3 or gs.coins != 520 or gs.shop_name != "Kape Corner" or not gs.is_tutorial_completed("day1_laundry"):
        print("[P1_SAVE] FAIL reload")
        failures += 1

    # 4. Corrupt primary (truncated JSON) -> recovers from valid backup (#1: day=2, coins=400)!
    var f_corrupt := FileAccess.open(primary, FileAccess.WRITE)
    f_corrupt.store_string("{\"schema_version\": 1, \"state\": {\"coins\": ")
    f_corrupt.close()
    gs.reset_to_defaults()
    if not sm.load_game(primary) or not sm.last_load_recovered_from_backup or gs.current_day != 2 or gs.coins != 400:
        print("[P1_SAVE] FAIL backup recovery day=%d coins=%d rec=%s" % [gs.current_day, gs.coins, str(sm.last_load_recovered_from_backup)])
        failures += 1

    # 5. Wrong field type & invalid negative coins rejected cleanly (no backup -> safe defaults)
    DirAccess.remove_absolute(backup)
    for bad_json in [
        "{\"schema_version\": 1, \"state\": {\"current_day\": \"two\", \"coins\": 300}}",
        "{\"schema_version\": 1, \"state\": {\"current_day\": 2, \"coins\": -50}}",
    ]:
        var fb := FileAccess.open(primary, FileAccess.WRITE)
        fb.store_string(bad_json)
        fb.close()
        if sm.load_game(primary):
            print("[P1_SAVE] FAIL invalid save accepted: ", bad_json)
            failures += 1

    # 6. Missing optional fields & legacy v0 migration
    var fv0 := FileAccess.open(primary, FileAccess.WRITE)
    fv0.store_string("{\"day\": 4, \"coins\": 615}")
    fv0.close()
    if not sm.load_game(primary) or gs.current_day != 4 or gs.coins != 615 or gs.shop_name != GameBalance.DEFAULT_SHOP_NAME:
        print("[P1_SAVE] FAIL v0 migration / missing optional keys")
        failures += 1

    # 7. Reset requires explicit confirmation
    if sm.reset_progress(false, primary) or gs.current_day != 4:
        print("[P1_SAVE] FAIL unconfirmed reset succeeded")
        failures += 1
    if not sm.reset_progress(true, primary) or gs.current_day != 1 or gs.coins != GameBalance.STARTING_COINS:
        print("[P1_SAVE] FAIL confirmed reset")
        failures += 1

    DirAccess.remove_absolute(primary)
    DirAccess.remove_absolute(backup)
    if created_sm:
        sm.queue_free()
    if created_gs:
        gs.queue_free()
    print("[P1_SAVE] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
