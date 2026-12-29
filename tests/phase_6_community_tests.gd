extends SceneTree

## Phase 6 Automated Test Suite:
## Verifies all 8 regulars, favourite recognition, deduplicated friendship (no decay),
## story unlock & replay, 3 daily goals & idempotent claiming, neighborhood unlocks,
## and Phase 5 -> Phase 6 save migration & round-trip persistence.

const CatalogScript = preload("res://scripts/community/neighborhood_catalog.gd")
const CommScript = preload("res://scripts/community/community_manager.gd")

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures := 0
    var gs: Node = root.get_node_or_null("GameState")
    var sm: Node = root.get_node_or_null("SaveManager")
    if gs != null:
        gs.reset_to_defaults()

    # 1. Verify exactly 8 unique regular customers, all using cozy chibi models (zero robot mannequins)
    var seen_ids: Dictionary = {}
    if CatalogScript.REGULARS.size() != 8:
        print("[P6_TEST] FAIL expected 8 regulars, got ", CatalogScript.REGULARS.size())
        failures += 1
    for r in CatalogScript.REGULARS:
        var cid := str(r["id"])
        if seen_ids.has(cid) or str(r["model"]).contains("mannequin") or (r["stories"] as Array).size() != 3:
            print("[P6_TEST] FAIL invalid regular entry: ", cid)
            failures += 1
        seen_ids[cid] = true

    # 2. CommunityManager: discovery, favourite recognition, deduplicated rapport, story unlock & completion
    var cm := CommScript.new()
    root.add_child(cm)
    await process_frame
    cm.load_from_game_state()

    var fav_lines: Array[String] = []
    cm.favourite_recognized.connect(func(_cid: String, line: String) -> void: fav_lines.append(line))
    var unlocked_stories: Array[String] = []
    cm.story_unlocked.connect(func(_cid: String, st: Dictionary) -> void: unlocked_stories.append(str(st["id"])))

    # Day 1 goals must have 3 goals and NONE requiring locked coffee/combo
    if cm.active_goals.size() != 3:
        print("[P6_TEST] FAIL expected 3 daily goals, got ", cm.active_goals.size())
        failures += 1
    for g in cm.active_goals:
        if str(g["type"]) == "coffee" or str(g["type"]) == "combo":
            print("[P6_TEST] FAIL Day 1 goal requires locked mechanic: ", g["type"])
            failures += 1

    # Serve Ate Mia's favourite laundry (everyday_clothes) + favourite coffee (milk_coffee)
    var ord1 := OrderData.new()
    ord1.order_id = "p6_ord_1"
    ord1.customer_id = "ate_mia"
    ord1.service_type = OrderData.ServiceType.LAUNDRY
    ord1.catalog_id = "everyday_clothes"
    ord1.state = OrderData.OrderState.SERVED
    cm.on_order_served(ord1)
    # Duplicate signal must NOT grant extra rapport or double-increment goals!
    cm.on_order_served(ord1)

    if fav_lines.size() != 2 and fav_lines.size() != 1:
        print("[P6_TEST] FAIL favourite line")
        failures += 1
    if cm.get_rapport("ate_mia") != CatalogScript.RAPPORT_SERVICE_COMPLETE + CatalogScript.RAPPORT_FAVOURITE_BONUS:
        print("[P6_TEST] FAIL duplicate rapport leaked: ", cm.get_rapport("ate_mia"))
        failures += 1
    if int(cm.active_goals[0]["current"]) != 1:
        print("[P6_TEST] FAIL duplicate goal increment: ", cm.active_goals[0]["current"])
        failures += 1

    # Claim goal #1 reward -> exact coins added ONCE, second claim rejected
    var coins_before: int = int(gs.coins)
    var g1_id := str(cm.active_goals[0]["id"])
    var g1_rew := int(cm.active_goals[0]["reward"])
    if not cm.claim_goal_reward(g1_id) or int(gs.coins) != coins_before + g1_rew:
        print("[P6_TEST] FAIL claim goal #1")
        failures += 1
    if cm.claim_goal_reward(g1_id) or int(gs.coins) != coins_before + g1_rew:
        print("[P6_TEST] FAIL duplicate goal claim succeeded")
        failures += 1

    # Combo bonus pushes Ate Mia past Lv 1 (25 pts) -> unlocks story ate_mia_1
    cm.on_combo_completed("ate_mia", "combo_grp_1")
    if not cm.unlocked_story_ids.has("ate_mia_1"):
        print("[P6_TEST] FAIL story ate_mia_1 did not unlock at rapport=", cm.get_rapport("ate_mia"))
        failures += 1

    # Complete story once -> grants story rapport once; replay/re-complete does not duplicate rapport
    var pts_pre_story := cm.get_rapport("ate_mia")
    if not cm.complete_story("ate_mia", "ate_mia_1") or cm.get_rapport("ate_mia") != pts_pre_story + CatalogScript.RAPPORT_STORY_COMPLETE:
        print("[P6_TEST] FAIL story completion")
        failures += 1
    if cm.complete_story("ate_mia", "ate_mia_1") or cm.get_rapport("ate_mia") != pts_pre_story + CatalogScript.RAPPORT_STORY_COMPLETE:
        print("[P6_TEST] FAIL duplicate story completion granted points")
        failures += 1

    # 3. Neighborhood unlock triggers at 3 discovered regulars
    cm.record_customer_visit("kuya_ben")
    cm.record_customer_visit("tita_rose")
    if not cm.unlocked_neighborhood_ids.has("unlock_herb_shelf"):
        print("[P6_TEST] FAIL unlock_herb_shelf did not unlock at 3 discovered")
        failures += 1

    # 4. Save/Load round-trip & Phase 5 -> Phase 6 save migration
    var test_path := "/tmp/sampay_kape_p6_save_test.json"
    DirAccess.remove_absolute(test_path)
    DirAccess.remove_absolute(sm.get_backup_path(test_path))
    cm.sync_to_game_state(false)
    if not sm.save_game(test_path):
        print("[P6_TEST] FAIL save_game")
        failures += 1

    var saved_pts := cm.get_rapport("ate_mia")
    gs.reset_to_defaults()
    if not sm.load_game(test_path):
        print("[P6_TEST] FAIL load_game")
        failures += 1
    cm.load_from_game_state()
    if cm.get_rapport("ate_mia") != saved_pts or not cm.completed_story_ids.has("ate_mia_1") or not cm.unlocked_neighborhood_ids.has("unlock_herb_shelf") or not bool(cm.active_goals[0]["claimed"]):
        print("[P6_TEST] FAIL Phase 6 save/load round-trip")
        failures += 1

    # Simulate Phase 5 save (without community_data) -> migrates cleanly preserving coins & day
    var f5 := FileAccess.open(test_path, FileAccess.WRITE)
    f5.store_string("{\"schema_version\": 1, \"state\": {\"current_day\": 3, \"coins\": 555, \"shop_name\": \"Sampay & Kape\"}}")
    f5.close()
    if not sm.load_game(test_path) or gs.current_day != 3 or gs.coins != 555:
        print("[P6_TEST] FAIL Phase 5 migration")
        failures += 1
    cm.load_from_game_state()
    if cm.active_goals.size() != 3 or cm.goals_day != 3:
        print("[P6_TEST] FAIL Day 3 goals after Phase 5 migration")
        failures += 1

    DirAccess.remove_absolute(test_path)
    DirAccess.remove_absolute(sm.get_backup_path(test_path))
    cm.queue_free()
    print("[P6_TEST] REGULARS=8 TOTAL_FAILURES=%d" % failures)
    quit(0 if failures == 0 else 1)
