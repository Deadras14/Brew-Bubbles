class_name OrderManager
extends Node

## Authoritative order & station simulation for Sampay & Kape (Phase 4).
## Owns Laundry workflow, Coffee workflow, Combined customer linking, Combo bonuses,
## atomic station reservations, and strict state transition validation.

signal order_created(order: OrderData)
signal order_updated(order: OrderData)
signal order_served(order: OrderData, reward: int)
signal order_cancelled(order: OrderData, reason: String)
signal combo_bonus_awarded(customer_name: String, bonus_amount: int)
signal status_feedback(message: String, is_warning: bool)
signal customer_all_orders_resolved(customer_id: String, happy: bool)
signal audio_hook(event_name: String)

var active_orders: Array[OrderData] = []
var all_orders_by_id: Dictionary = {}
var stations: Dictionary = {} # station_id -> {id, kind, occupied_by}
var processing_paused: bool = false

var _next_order_seq: int = 1
var _elapsed_clock: float = 0.0

func _gs() -> Node:
    return get_node_or_null("/root/GameState")

func _ready() -> void:
    reset_all_stations()

func reset_all_stations() -> void:
    stations.clear()
    for i in range(GameBalance.WASHER_COUNT):
        var sid := "washer_%d" % i
        stations[sid] = {"id": sid, "kind": "washer", "occupied_by": ""}
    for i in range(GameBalance.DRYER_COUNT):
        var sid := "dryer_%d" % i
        stations[sid] = {"id": sid, "kind": "dryer", "occupied_by": ""}
    for i in range(GameBalance.FOLDING_STATION_COUNT):
        var sid := "folding_%d" % i
        stations[sid] = {"id": sid, "kind": "folding", "occupied_by": ""}
    for i in range(GameBalance.ESPRESSO_MACHINE_COUNT):
        var sid := "espresso_%d" % i
        stations[sid] = {"id": sid, "kind": "espresso", "occupied_by": ""}

func clear_all_orders() -> void:
    active_orders.clear()
    all_orders_by_id.clear()
    reset_all_stations()

func set_paused(paused: bool) -> void:
    processing_paused = paused

func can_accept_new_order() -> bool:
    return active_orders.size() < GameBalance.MAX_ACTIVE_ORDERS

func create_laundry_order(
    customer_id: String,
    customer_name: String,
    catalog_id: String = "everyday_clothes",
    customer_ref: CustomerActor = null,
    combo_group_id: String = ""
) -> OrderData:
    if not GameBalance.LAUNDRY_CATALOG.has(catalog_id):
        catalog_id = "everyday_clothes"
    var def: Dictionary = GameBalance.LAUNDRY_CATALOG[catalog_id]

    var order := OrderData.new()
    order.order_id = "ORD_%04d" % _next_order_seq
    _next_order_seq += 1
    order.customer_id = customer_id
    order.customer_name = customer_name
    order.customer_ref = customer_ref
    order.combo_group_id = combo_group_id
    order.is_part_of_combo = not combo_group_id.is_empty()
    order.service_type = OrderData.ServiceType.LAUNDRY
    order.state = OrderData.OrderState.NEW
    order.laundry_step = OrderData.LaundryStep.RECEIVE
    order.catalog_id = catalog_id
    order.display_title = def["title"]
    order.quoted_reward = int(def["reward"])
    order.patience_remaining = float(def["patience"])
    order.max_patience = float(def["patience"])
    order.created_timestamp = _elapsed_clock

    active_orders.append(order)
    all_orders_by_id[order.order_id] = order
    _sync_customer_order_bubble(order)
    audio_hook.emit("laundry_basket_placed")
    order_created.emit(order)
    return order

func create_coffee_order(
    customer_id: String,
    customer_name: String,
    recipe_id: String = "brewed_coffee",
    customer_ref: CustomerActor = null,
    combo_group_id: String = ""
) -> OrderData:
    if not GameBalance.COFFEE_MENU.has(recipe_id):
        recipe_id = "brewed_coffee"
    var def: Dictionary = GameBalance.COFFEE_MENU[recipe_id]

    var order := OrderData.new()
    order.order_id = "ORD_%04d" % _next_order_seq
    _next_order_seq += 1
    order.customer_id = customer_id
    order.customer_name = customer_name
    order.customer_ref = customer_ref
    order.combo_group_id = combo_group_id
    order.is_part_of_combo = not combo_group_id.is_empty()
    order.service_type = OrderData.ServiceType.COFFEE
    order.state = OrderData.OrderState.NEW
    order.coffee_step = OrderData.CoffeeStep.RECEIVE
    order.catalog_id = recipe_id
    order.display_title = def["title"]
    order.required_topping = def["required_topping"]
    order.topping_label = def["topping_label"]
    order.quoted_reward = int(def["reward"])
    order.patience_remaining = float(def["patience"])
    order.max_patience = float(def["patience"])
    order.created_timestamp = _elapsed_clock

    active_orders.append(order)
    all_orders_by_id[order.order_id] = order
    _sync_customer_order_bubble(order)
    order_created.emit(order)
    return order

func create_combined_orders(
    customer_id: String,
    customer_name: String,
    laundry_id: String,
    coffee_id: String,
    customer_ref: CustomerActor = null
) -> Array[OrderData]:
    var group_id := "COMBO_%s_%04d" % [customer_id, _next_order_seq]
    var laundry := create_laundry_order(customer_id, customer_name, laundry_id, customer_ref, group_id)
    var coffee := create_coffee_order(customer_id, customer_name, coffee_id, customer_ref, group_id)
    return [laundry, coffee]

# ---------------- STATE TRANSITIONS ----------------

func accept_order(order: OrderData) -> bool:
    if order == null or order.state != OrderData.OrderState.NEW:
        return false
    order.state = OrderData.OrderState.ACCEPTED
    order_updated.emit(order)
    return true

# ---- LAUNDRY WORKFLOW ----

func assign_washer(order: OrderData, preferred_station_id: String = "") -> bool:
    if order == null or order.service_type != OrderData.ServiceType.LAUNDRY or order.is_terminal():
        return false
    if order.state != OrderData.OrderState.ACCEPTED and order.state != OrderData.OrderState.WAITING_FOR_STATION:
        return false
    if order.laundry_step != OrderData.LaundryStep.RECEIVE:
        return false

    var sid := _claim_station("washer", order.order_id, preferred_station_id)
    if sid.is_empty():
        order.state = OrderData.OrderState.WAITING_FOR_STATION
        status_feedback.emit("All washers are busy right now.", true)
        order_updated.emit(order)
        return false

    var gs := _gs()
    if gs == null or not gs.consume_supply("detergent", 1):
        _release_station(sid, order.order_id)
        status_feedback.emit("Out of detergent. Open Supplies to restock.", true)
        return false

    var def: Dictionary = GameBalance.LAUNDRY_CATALOG[order.catalog_id]
    order.assigned_station_id = sid
    order.laundry_step = OrderData.LaundryStep.WASH
    order.state = OrderData.OrderState.IN_PROGRESS
    var wash_mult := 0.70 if (gs != null and gs.has_upgrade("upgrade_fast_wash")) else 1.0
    order.step_total_time = float(def["wash_time"]) * wash_mult
    order.step_remaining_time = order.step_total_time
    order.step_timer_finished = false
    audio_hook.emit("washer_starts")
    status_feedback.emit("Washing %s..." % order.display_title, false)
    order_updated.emit(order)
    return true

func transfer_to_dryer(order: OrderData, preferred_station_id: String = "") -> bool:
    if order == null or order.service_type != OrderData.ServiceType.LAUNDRY or order.is_terminal():
        return false
    if order.laundry_step != OrderData.LaundryStep.WASH or not order.step_timer_finished:
        status_feedback.emit("Wash is not finished yet.", true)
        return false

    var sid := _claim_station("dryer", order.order_id, preferred_station_id)
    if sid.is_empty():
        status_feedback.emit("All dryers are busy right now.", true)
        return false

    _release_station(order.assigned_station_id, order.order_id)
    var def: Dictionary = GameBalance.LAUNDRY_CATALOG[order.catalog_id]
    var gs := _gs()
    order.assigned_station_id = sid
    order.laundry_step = OrderData.LaundryStep.DRY
    order.state = OrderData.OrderState.IN_PROGRESS
    var dry_mult := 0.70 if (gs != null and gs.has_upgrade("upgrade_fast_dry")) else 1.0
    order.step_total_time = float(def["dry_time"]) * dry_mult
    order.step_remaining_time = order.step_total_time
    order.step_timer_finished = false
    audio_hook.emit("dryer_starts")
    status_feedback.emit("Drying %s..." % order.display_title, false)
    order_updated.emit(order)
    return true

func transfer_to_folding(order: OrderData, preferred_station_id: String = "") -> bool:
    if order == null or order.service_type != OrderData.ServiceType.LAUNDRY or order.is_terminal():
        return false
    if order.laundry_step != OrderData.LaundryStep.DRY or not order.step_timer_finished:
        status_feedback.emit("Dryer is still running.", true)
        return false

    var sid := _claim_station("folding", order.order_id, preferred_station_id)
    if sid.is_empty():
        status_feedback.emit("Folding tables are busy right now.", true)
        return false

    _release_station(order.assigned_station_id, order.order_id)
    var def: Dictionary = GameBalance.LAUNDRY_CATALOG[order.catalog_id]
    order.assigned_station_id = sid
    order.laundry_step = OrderData.LaundryStep.FOLD
    order.state = OrderData.OrderState.IN_PROGRESS
    order.step_total_time = float(def["fold_time"])
    order.step_remaining_time = order.step_total_time
    order.step_timer_finished = false
    status_feedback.emit("Folding %s..." % order.display_title, false)
    order_updated.emit(order)
    return true

func finish_folding_now(order: OrderData) -> bool:
    if order == null or order.service_type != OrderData.ServiceType.LAUNDRY or order.is_terminal():
        return false
    if order.laundry_step != OrderData.LaundryStep.FOLD:
        return false
    order.step_remaining_time = 0.0
    order.step_timer_finished = true
    _release_station(order.assigned_station_id, order.order_id)
    order.assigned_station_id = ""
    order.laundry_step = OrderData.LaundryStep.HANDOVER
    order.state = OrderData.OrderState.READY_FOR_HANDOVER
    audio_hook.emit("folding_complete")
    status_feedback.emit("Ready to return to %s!" % order.customer_name, false)
    order_updated.emit(order)
    return true

# ---- COFFEE WORKFLOW ----

func start_coffee_brew(order: OrderData, preferred_station_id: String = "") -> bool:
    if order == null or order.service_type != OrderData.ServiceType.COFFEE or order.is_terminal():
        return false
    if order.state != OrderData.OrderState.ACCEPTED and order.state != OrderData.OrderState.WAITING_FOR_STATION:
        return false
    if order.coffee_step != OrderData.CoffeeStep.RECEIVE:
        return false

    var sid := _claim_station("espresso", order.order_id, preferred_station_id)
    if sid.is_empty():
        order.state = OrderData.OrderState.WAITING_FOR_STATION
        status_feedback.emit("Espresso machine is busy right now.", true)
        order_updated.emit(order)
        return false

    var def: Dictionary = GameBalance.COFFEE_MENU[order.catalog_id]
    var category := str(def.get("category", "coffee"))
    var gs := _gs()
    if category == "coffee":
        if gs == null or not gs.consume_supply("coffee_beans", 1):
            _release_station(sid, order.order_id)
            status_feedback.emit("Out of coffee beans. Open Supplies to restock.", true)
            return false

    order.assigned_station_id = sid
    order.coffee_step = OrderData.CoffeeStep.BREW
    order.state = OrderData.OrderState.IN_PROGRESS
    var brew_mult := 0.70 if (gs != null and gs.has_upgrade("upgrade_fast_brew")) else 1.0
    order.step_total_time = float(def["brew_time"]) * brew_mult
    order.step_remaining_time = order.step_total_time
    order.step_timer_finished = false
    audio_hook.emit("coffee_brew_starts")
    var prep_verb := "Brewing" if category == "coffee" else "Plating"
    status_feedback.emit("%s %s..." % [prep_verb, order.display_title], false)
    order_updated.emit(order)
    return true

func apply_coffee_topping(order: OrderData, topping_id: String) -> bool:
    if order == null or order.service_type != OrderData.ServiceType.COFFEE or order.is_terminal():
        return false
    if order.coffee_step != OrderData.CoffeeStep.ADD_TOPPING:
        status_feedback.emit("Finish brewing before adding toppings.", true)
        return false
    if topping_id != order.required_topping:
        # Gentle correction without destroying the order.
        status_feedback.emit("Oops! %s needs %s." % [order.display_title, order.topping_label], true)
        return false

    var required_supply := ""
    if topping_id == "milk":
        required_supply = "milk"
    elif topping_id == "ice":
        required_supply = "ice"
    if not required_supply.is_empty():
        var gs := _gs()
        if gs == null or not gs.consume_supply(required_supply, 1):
            status_feedback.emit("Not enough %s. Open Supplies to restock." % required_supply, true)
            return false

    _release_station(order.assigned_station_id, order.order_id)
    order.assigned_station_id = ""
    order.coffee_step = OrderData.CoffeeStep.HANDOVER
    order.state = OrderData.OrderState.READY_FOR_HANDOVER
    audio_hook.emit("coffee_ready")
    status_feedback.emit("%s is ready to serve!" % order.display_title, false)
    order_updated.emit(order)
    return true

# ---- SERVE / CANCEL ----

func serve_order(order: OrderData) -> bool:
    if order == null or order.state != OrderData.OrderState.READY_FOR_HANDOVER or order.reward_paid:
        return false

    _release_station(order.assigned_station_id, order.order_id)
    order.assigned_station_id = ""
    order.state = OrderData.OrderState.SERVED
    order.final_reward = order.quoted_reward
    order.reward_paid = true
    order.completed_timestamp = _elapsed_clock
    active_orders.erase(order)

    var gs := _gs()
    if gs != null:
        gs.award_order_payment(order.order_id, order.get_service_key(), order.final_reward)
    audio_hook.emit("service_served")
    audio_hook.emit("coins_earned")
    status_feedback.emit("Payment received! +₱%d" % order.final_reward, false)
    order_served.emit(order, order.final_reward)

    _check_combo_and_customer_resolution(order)
    return true

func cancel_order(order: OrderData, reason: String = "cancelled", is_expired: bool = false) -> bool:
    if order == null or order.is_terminal():
        return false
    _release_station(order.assigned_station_id, order.order_id)
    order.assigned_station_id = ""
    order.state = OrderData.OrderState.EXPIRED if is_expired else OrderData.OrderState.CANCELLED
    order.final_reward = 0
    order.completed_timestamp = _elapsed_clock
    active_orders.erase(order)

    var gs := _gs()
    if gs != null:
        gs.record_cancelled_order()
    order_cancelled.emit(order, reason)

    if not has_active_orders_for_customer(order.customer_id):
        customer_all_orders_resolved.emit(order.customer_id, false)
    return true

func cancel_orders_for_customer(customer_id: String, reason: String = "customer_left") -> void:
    for order in active_orders.duplicate():
        if order.customer_id == customer_id:
            cancel_order(order, reason, false)

func has_active_orders_for_customer(customer_id: String) -> bool:
    for order in active_orders:
        if order.customer_id == customer_id and order.is_active():
            return true
    return false

func get_station_summary(kind: String) -> Dictionary:
    var total := 0
    var busy := 0
    for sid in stations:
        var st: Dictionary = stations[sid]
        if st["kind"] == kind:
            total += 1
            if not String(st["occupied_by"]).is_empty():
                busy += 1
    return {"total": total, "busy": busy, "free": total - busy}

# ---------------- TICK TIMERS ----------------

func _process(delta: float) -> void:
    if processing_paused:
        return
    step_simulation(delta)

func step_simulation(delta: float) -> void:
    _elapsed_clock += delta
    for order in active_orders.duplicate():
        if order.is_terminal():
            continue

        # 1. Process active station timer.
        if order.state == OrderData.OrderState.IN_PROGRESS and not order.step_timer_finished:
            order.step_remaining_time = maxf(0.0, order.step_remaining_time - delta)
            if order.step_remaining_time <= 0.0:
                order.step_timer_finished = true
                _on_step_timer_completed(order)
            else:
                order_updated.emit(order)

        # 2. Patience ticks while waiting (paused only when already ready for handover grace).
        if order.state != OrderData.OrderState.READY_FOR_HANDOVER:
            order.patience_remaining = maxf(0.0, order.patience_remaining - delta)
            _sync_customer_order_bubble(order)
            if not order.patience_warning_emitted and order.patience_remaining <= order.max_patience * 0.30:
                order.patience_warning_emitted = true
                audio_hook.emit("order_warning")
                order_updated.emit(order)
            elif order.patience_remaining <= 0.0:
                cancel_order(order, "patience_expired", true)

func _sync_customer_order_bubble(order: OrderData) -> void:
    if order == null or order.customer_ref == null or not is_instance_valid(order.customer_ref):
        return
    if order.is_terminal():
        order.customer_ref.clear_order_bubble()
        return
    var kind := "combo" if order.is_part_of_combo else ("laundry" if order.service_type == OrderData.ServiceType.LAUNDRY else "coffee")
    var title := "Laundry + Kape" if order.is_part_of_combo else order.display_title
    var ratio := order.patience_remaining / maxf(1.0, order.max_patience)
    order.customer_ref.set_order_bubble(kind, title, ratio, order.patience_remaining)

func _on_step_timer_completed(order: OrderData) -> void:
    if order.service_type == OrderData.ServiceType.LAUNDRY:
        match order.laundry_step:
            OrderData.LaundryStep.WASH:
                audio_hook.emit("wash_complete")
                status_feedback.emit("Wash done! Move %s to the dryer." % order.display_title, false)
            OrderData.LaundryStep.DRY:
                audio_hook.emit("dry_complete")
                status_feedback.emit("Dryer done! Ready to fold %s." % order.display_title, false)
            OrderData.LaundryStep.FOLD:
                finish_folding_now(order)
                return
    else:
        if order.coffee_step == OrderData.CoffeeStep.BREW:
            if order.required_topping == "none":
                _release_station(order.assigned_station_id, order.order_id)
                order.assigned_station_id = ""
                order.coffee_step = OrderData.CoffeeStep.HANDOVER
                order.state = OrderData.OrderState.READY_FOR_HANDOVER
                audio_hook.emit("coffee_ready")
                status_feedback.emit("%s is ready to serve!" % order.display_title, false)
            else:
                order.coffee_step = OrderData.CoffeeStep.ADD_TOPPING
                status_feedback.emit("Coffee brewed! %s." % order.topping_label, false)
    order_updated.emit(order)

func is_combo_completed(combo_group_id: String) -> bool:
    if combo_group_id.is_empty():
        return false
    var has_laundry_served := false
    var has_coffee_served := false
    for oid in all_orders_by_id:
        var o: OrderData = all_orders_by_id[oid]
        if o.combo_group_id == combo_group_id and o.state == OrderData.OrderState.SERVED:
            if o.service_type == OrderData.ServiceType.LAUNDRY:
                has_laundry_served = true
            elif o.service_type == OrderData.ServiceType.COFFEE:
                has_coffee_served = true
    return has_laundry_served and has_coffee_served

func _check_combo_and_customer_resolution(served_order: OrderData) -> void:
    # Check combo eligibility when linked laundry + coffee orders are both SERVED.
    if served_order.is_part_of_combo and not served_order.combo_group_id.is_empty():
        var has_laundry_served := false
        var has_coffee_served := false
        for oid in all_orders_by_id:
            var o: OrderData = all_orders_by_id[oid]
            if o.combo_group_id == served_order.combo_group_id and o.state == OrderData.OrderState.SERVED:
                if o.service_type == OrderData.ServiceType.LAUNDRY:
                    has_laundry_served = true
                elif o.service_type == OrderData.ServiceType.COFFEE:
                    has_coffee_served = true
        if has_laundry_served and has_coffee_served:
            var gs := _gs()
            if gs != null and gs.award_combo_bonus(served_order.combo_group_id, GameBalance.COMBO_BONUS_COINS):
                audio_hook.emit("combo_bonus")
                status_feedback.emit("Laundry + Kape Combo! +%d S-Coins" % GameBalance.COMBO_BONUS_COINS, false)
                combo_bonus_awarded.emit(served_order.customer_name, GameBalance.COMBO_BONUS_COINS)

    if not has_active_orders_for_customer(served_order.customer_id):
        customer_all_orders_resolved.emit(served_order.customer_id, true)

func _claim_station(kind: String, order_id: String, preferred_id: String = "") -> String:
    if not preferred_id.is_empty() and stations.has(preferred_id):
        var pref: Dictionary = stations[preferred_id]
        if pref["kind"] == kind and String(pref["occupied_by"]).is_empty():
            pref["occupied_by"] = order_id
            return preferred_id
        return "" # Requested specific station is busy or wrong kind.

    for sid in stations:
        var st: Dictionary = stations[sid]
        if st["kind"] == kind and String(st["occupied_by"]).is_empty():
            st["occupied_by"] = order_id
            return sid
    return ""

func _release_station(station_id: String, order_id: String) -> void:
    if station_id.is_empty() or not stations.has(station_id):
        return
    var st: Dictionary = stations[station_id]
    if st["occupied_by"] == order_id:
        st["occupied_by"] = ""
