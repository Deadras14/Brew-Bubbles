class_name CommunityManager
extends Node

## Authoritative Phase 6 Manager for:
## - Eight Regular Customers (discovery, visits, favourite recognition)
## - Friendship / Rapport (deduplicated, never decays, no login pressure)
## - Customer Story Events (unlock, trigger, replay)
## - Three Fair Daily Goals (event-driven, idempotent rewards)
## - Neighborhood Unlocks & Next-Step Previews

signal customer_discovered(customer_id: String, display_name: String)
signal rapport_changed(customer_id: String, new_points: int, new_level: int, leveled_up: bool)
signal favourite_recognized(customer_id: String, line: String)
signal story_unlocked(customer_id: String, story_dict: Dictionary)
signal story_completed(customer_id: String, story_id: String)
signal daily_goals_changed()
signal daily_goal_claimed(goal_id: String, reward: int)
signal neighborhood_unlocked(unlock_dict: Dictionary)

var discovered_ids: Dictionary = {} # customer_id -> true
var rapport_points: Dictionary = {} # customer_id -> int
var visit_counts: Dictionary = {} # customer_id -> int
var unlocked_story_ids: Dictionary = {} # story_id -> true
var completed_story_ids: Dictionary = {} # story_id -> true
var unlocked_neighborhood_ids: Dictionary = {} # unlock_id -> true

# Daily goals state for current in-game day
var goals_day: int = 0
var active_goals: Array[Dictionary] = [] # [{id, type, title, desc, target, current, reward, claimed}]

# Deduplication ledgers so repeated signals never double-grant rapport or goal progress
var _processed_rapport_events: Dictionary = {}
var _processed_goal_events: Dictionary = {}
var _pending_story_queue: Array[Dictionary] = []

func _gs() -> Node:
    return get_node_or_null("/root/GameState")

func _sm() -> Node:
    return get_node_or_null("/root/SaveManager")

func load_from_game_state() -> void:
    var gs := _gs()
    var data: Dictionary = {}
    if gs != null and "community_data" in gs and gs.community_data is Dictionary:
        data = gs.community_data
    from_save_dict(data)
    var cur_day: int = int(gs.current_day) if gs != null else 1
    ensure_daily_goals_for_day(cur_day)

func sync_to_game_state(trigger_save: bool = false) -> void:
    var gs := _gs()
    if gs != null and "community_data" in gs:
        gs.community_data = to_save_dict()
    if trigger_save:
        var sm := _sm()
        if sm != null:
            sm.save_game()

func ensure_daily_goals_for_day(day_number: int) -> void:
    if goals_day == day_number and active_goals.size() == 3:
        return
    goals_day = day_number
    active_goals.clear()
    _processed_goal_events.clear()
    for tmpl in NeighborhoodCatalog.build_daily_goals_for_day(day_number):
        var g := tmpl.duplicate(true)
        g["current"] = 0
        g["claimed"] = false
        active_goals.append(g)
    sync_to_game_state(false)
    daily_goals_changed.emit()

func record_customer_visit(customer_id: String) -> void:
    var reg := NeighborhoodCatalog.get_regular(customer_id)
    if reg.is_empty():
        return
    var first_time := not discovered_ids.has(customer_id)
    discovered_ids[customer_id] = true
    visit_counts[customer_id] = int(visit_counts.get(customer_id, 0)) + 1
    if first_time:
        customer_discovered.emit(customer_id, str(reg["name"]))
    _evaluate_unlocks()
    sync_to_game_state(false)

func on_order_served(order: OrderData) -> void:
    if order == null or order.state != OrderData.OrderState.SERVED:
        return
    var cid := order.customer_id
    var reg := NeighborhoodCatalog.get_regular(cid)
    var is_fav := false
    if not reg.is_empty():
        record_customer_visit(cid)
        var gain := NeighborhoodCatalog.RAPPORT_SERVICE_COMPLETE
        if order.service_type == OrderData.ServiceType.COFFEE and order.catalog_id == str(reg["fav_coffee"]):
            is_fav = true
            gain += NeighborhoodCatalog.RAPPORT_FAVOURITE_BONUS
            favourite_recognized.emit(cid, str(reg["fav_coffee_line"]))
        elif order.service_type == OrderData.ServiceType.LAUNDRY and order.catalog_id == str(reg["fav_laundry"]):
            is_fav = true
            gain += NeighborhoodCatalog.RAPPORT_FAVOURITE_BONUS
            favourite_recognized.emit(cid, str(reg["fav_laundry_line"]))
        add_rapport(cid, gain, "order:" + order.order_id)

    # Progress daily goals using deduplicated event IDs
    var stype := "laundry" if order.service_type == OrderData.ServiceType.LAUNDRY else "coffee"
    _increment_goals(stype, "goal_srv:" + order.order_id)
    _increment_goals("any_service", "goal_any:" + order.order_id)
    if is_fav:
        _increment_goals("favourite", "goal_fav:" + order.order_id)
    sync_to_game_state(true)

func on_combo_completed(customer_id: String, combo_group_id: String) -> void:
    var reg := NeighborhoodCatalog.get_regular(customer_id)
    if not reg.is_empty():
        add_rapport(customer_id, NeighborhoodCatalog.RAPPORT_COMBO_BONUS, "combo:" + combo_group_id)
    _increment_goals("combo", "goal_combo:" + combo_group_id)
    sync_to_game_state(true)

func on_upgrade_purchased(upgrade_id: String) -> void:
    if upgrade_id.is_empty():
        return
    _increment_goals("upgrade", "goal_upg:" + upgrade_id)
    sync_to_game_state(true)

func add_rapport(customer_id: String, points: int, event_id: String) -> bool:
    if points <= 0 or event_id.is_empty():
        return false
    if _processed_rapport_events.has(event_id):
        return false # Duplicate rapport event blocked.
    var reg := NeighborhoodCatalog.get_regular(customer_id)
    if reg.is_empty():
        return false
    _processed_rapport_events[event_id] = true
    discovered_ids[customer_id] = true

    var old_pts := int(rapport_points.get(customer_id, 0))
    var old_lv := int(NeighborhoodCatalog.get_level_for_points(old_pts)["level"])
    var new_pts := old_pts + points
    rapport_points[customer_id] = new_pts
    var new_lv := int(NeighborhoodCatalog.get_level_for_points(new_pts)["level"])
    var leveled_up := new_lv > old_lv

    rapport_changed.emit(customer_id, new_pts, new_lv, leveled_up)
    _check_story_unlocks(customer_id, new_lv)
    _evaluate_unlocks()
    sync_to_game_state(false)
    return true

func get_rapport(customer_id: String) -> int:
    return int(rapport_points.get(customer_id, 0))

func get_friendship_level(customer_id: String) -> Dictionary:
    return NeighborhoodCatalog.get_level_for_points(get_rapport(customer_id))

func pop_pending_story() -> Dictionary:
    if _pending_story_queue.is_empty():
        return {}
    return _pending_story_queue.pop_front()

func complete_story(customer_id: String, story_id: String) -> bool:
    if story_id.is_empty() or not unlocked_story_ids.has(story_id):
        return false
    var first_complete := not completed_story_ids.has(story_id)
    completed_story_ids[story_id] = true
    if first_complete:
        add_rapport(customer_id, NeighborhoodCatalog.RAPPORT_STORY_COMPLETE, "story:" + story_id)
        story_completed.emit(customer_id, story_id)
        _evaluate_unlocks()
        sync_to_game_state(true)
    return first_complete

func claim_goal_reward(goal_id: String) -> bool:
    for g in active_goals:
        if str(g["id"]) == goal_id:
            if bool(g["claimed"]) or int(g["current"]) < int(g["target"]):
                return false
            g["claimed"] = true
            var reward := int(g["reward"])
            var gs := _gs()
            if gs != null and reward > 0:
                gs.add_coins(reward)
            daily_goal_claimed.emit(goal_id, reward)
            daily_goals_changed.emit()
            sync_to_game_state(true)
            return true
    return false

func get_goals_completed_count() -> int:
    var n := 0
    for g in active_goals:
        if int(g["current"]) >= int(g["target"]):
            n += 1
    return n

func get_next_unlock_preview() -> Dictionary:
    for u in NeighborhoodCatalog.NEIGHBORHOOD_UNLOCKS:
        if not unlocked_neighborhood_ids.has(u["id"]):
            var out := u.duplicate(true)
            out["progress"] = _get_unlock_metric(str(u["req_type"]))
            return out
    return {}

func _increment_goals(goal_type: String, event_id: String) -> void:
    if _processed_goal_events.has(event_id):
        return
    _processed_goal_events[event_id] = true
    var changed := false
    for g in active_goals:
        if str(g["type"]) == goal_type and int(g["current"]) < int(g["target"]):
            g["current"] = mini(int(g["target"]), int(g["current"]) + 1)
            changed = true
    if changed:
        daily_goals_changed.emit()

func _check_story_unlocks(customer_id: String, level: int) -> void:
    var reg := NeighborhoodCatalog.get_regular(customer_id)
    if reg.is_empty():
        return
    for st in reg["stories"]:
        var sid := str(st["id"])
        if level >= int(st["req_level"]) and not unlocked_story_ids.has(sid):
            unlocked_story_ids[sid] = true
            var payload: Dictionary = (st as Dictionary).duplicate(true)
            payload["customer_id"] = customer_id
            payload["customer_name"] = str(reg["name"])
            _pending_story_queue.append(payload)
            story_unlocked.emit(customer_id, payload)

func _evaluate_unlocks() -> void:
    for u in NeighborhoodCatalog.NEIGHBORHOOD_UNLOCKS:
        var uid := str(u["id"])
        if unlocked_neighborhood_ids.has(uid):
            continue
        if _get_unlock_metric(str(u["req_type"])) >= int(u["req_value"]):
            unlocked_neighborhood_ids[uid] = true
            neighborhood_unlocked.emit(u)

func _get_unlock_metric(req_type: String) -> int:
    match req_type:
        "discovered":
            return discovered_ids.size()
        "stories":
            return completed_story_ids.size()
        "friendly_count":
            var cnt := 0
            for cid in rapport_points.keys():
                if int(NeighborhoodCatalog.get_level_for_points(int(rapport_points[cid]))["level"]) >= 2:
                    cnt += 1
            return cnt
    return 0

func to_save_dict() -> Dictionary:
    return {
        "discovered_ids": discovered_ids.keys(),
        "rapport_points": rapport_points.duplicate(true),
        "visit_counts": visit_counts.duplicate(true),
        "unlocked_story_ids": unlocked_story_ids.keys(),
        "completed_story_ids": completed_story_ids.keys(),
        "unlocked_neighborhood_ids": unlocked_neighborhood_ids.keys(),
        "goals_day": goals_day,
        "active_goals": active_goals.duplicate(true),
    }

func from_save_dict(data: Dictionary) -> void:
    discovered_ids.clear()
    rapport_points.clear()
    visit_counts.clear()
    unlocked_story_ids.clear()
    completed_story_ids.clear()
    unlocked_neighborhood_ids.clear()
    active_goals.clear()
    _processed_rapport_events.clear()
    _processed_goal_events.clear()
    _pending_story_queue.clear()

    if data.is_empty():
        goals_day = 0
        return

    for cid in data.get("discovered_ids", []):
        if not NeighborhoodCatalog.get_regular(str(cid)).is_empty():
            discovered_ids[str(cid)] = true
    var rp: Variant = data.get("rapport_points", {})
    if rp is Dictionary:
        for k in (rp as Dictionary).keys():
            if not NeighborhoodCatalog.get_regular(str(k)).is_empty():
                rapport_points[str(k)] = maxi(0, int(rp[k]))
    var vc: Variant = data.get("visit_counts", {})
    if vc is Dictionary:
        for k in (vc as Dictionary).keys():
            visit_counts[str(k)] = maxi(0, int(vc[k]))
    for sid in data.get("unlocked_story_ids", []):
        unlocked_story_ids[str(sid)] = true
    for sid in data.get("completed_story_ids", []):
        completed_story_ids[str(sid)] = true
    for uid in data.get("unlocked_neighborhood_ids", []):
        unlocked_neighborhood_ids[str(uid)] = true

    goals_day = int(data.get("goals_day", 0))
    var ag: Variant = data.get("active_goals", [])
    if ag is Array:
        for item in ag:
            if item is Dictionary:
                active_goals.append((item as Dictionary).duplicate(true))
