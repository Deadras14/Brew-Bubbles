extends SceneTree

## Phase 1 Automated Test 1: GameState Authoritative State, Transactions & Signals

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
    await process_frame
    gs.reset_to_defaults()

    # 1. Fresh install defaults
    if gs.current_day != 1 or gs.in_game_minutes != 480 or gs.shop_is_open or gs.shop_name != "Sampay & Kape" or gs.coins != GameBalance.STARTING_COINS:
        print("[P1_STATE] FAIL defaults")
        failures += 1

    # 2. Coin signals & validation (reject negative/zero/insufficient)
    var sig := {"coin_events": 0, "open_events": 0}
    gs.coins_changed.connect(func(_n: int, _d: int) -> void: sig["coin_events"] += 1)
    gs.shop_open_state_changed.connect(func(_o: bool) -> void: sig["open_events"] += 1)

    if gs.add_coins(0) or gs.add_coins(-10) or sig["coin_events"] != 0:
        print("[P1_STATE] FAIL invalid add_coins accepted")
        failures += 1
    if not gs.add_coins(50) or gs.coins != GameBalance.STARTING_COINS + 50 or sig["coin_events"] != 1:
        print("[P1_STATE] FAIL valid add_coins")
        failures += 1
    if gs.spend_coins(-5) or gs.spend_coins(999999) or sig["coin_events"] != 1:
        print("[P1_STATE] FAIL invalid spend_coins accepted")
        failures += 1
    if not gs.spend_coins(40) or gs.coins != GameBalance.STARTING_COINS + 10 or sig["coin_events"] != 2:
        print("[P1_STATE] FAIL valid spend_coins")
        failures += 1

    # 3. Open/Close Shop state & signals preserve coins
    gs.open_shop()
    gs.close_shop()
    if gs.shop_is_open or sig["open_events"] != 2 or gs.coins != GameBalance.STARTING_COINS + 10:
        print("[P1_STATE] FAIL open/close shop")
        failures += 1

    # 4. Shop name validation
    if gs.set_shop_name("   ") or not gs.set_shop_name("Tita's Sampay & Kape") or gs.shop_name != "Tita's Sampay & Kape":
        print("[P1_STATE] FAIL shop_name")
        failures += 1

    if created_gs:
        gs.queue_free()
    print("[P1_STATE] TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
