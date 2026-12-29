class_name StaffActor
extends CharacterActor

## Autonomous shop staff actor for Sampay & Kape.
## Walks smoothly between shop stations using NavigationAgent3D, plays the
## procedural working animation at stations, assists with real Laundry & Coffee
## orders when the shop is open, and performs cozy shop-keeping routines when idle.

enum StaffState {
    IDLE,
    MOVING,
    WORKING,
}

@export var staff_role: String = ""
@export var move_speed: float = 2.85
@export var acceleration: float = 14.0
@export var arrival_distance: float = 0.42
@export var order_work_duration: float = 1.35
@export var routine_work_duration: float = 2.15
@export var idle_cooldown: float = 1.25

var staff_state: StaffState = StaffState.IDLE
var movement_paused: bool = false
var current_task_label: String = "Ready on duty"

static var _claimed_orders: Dictionary = {} # order_id -> staff instance_id

var _order_manager: OrderManager = null
var _target_station: Dictionary = {}
var _active_order: OrderData = null
var _active_action_id: String = ""
var _active_payload: String = ""
var _state_timer: float = 0.8
var _stuck_timer: float = 0.0
var _last_progress_pos: Vector3 = Vector3.ZERO
var _routine_index: int = 0
var _stand_offset: Vector3 = Vector3.ZERO

func _ready() -> void:
    super._ready()
    nav_agent.path_desired_distance = 0.32
    nav_agent.target_desired_distance = arrival_distance
    nav_agent.radius = 0.34
    # Offset each staff member slightly so two actors at a wide station never overlap.
    var role_lc := staff_role.to_lower()
    if role_lc.contains("laundry"):
        _stand_offset = Vector3(-0.65, 0.0, 0.0)
        _state_timer = 0.55
    else:
        _stand_offset = Vector3(0.65, 0.0, 0.0)
        _state_timer = 1.10

func _exit_tree() -> void:
    _release_claimed_order()

func setup_work_ai(manager: OrderManager) -> void:
    _order_manager = manager

func dispatch_to_order(order: OrderData) -> bool:
    # Immediately pull staff off idle or routine chores when the player selects/queues an actionable order!
    if movement_paused or order == null or order.is_terminal() or _order_manager == null:
        return false
    var gs := get_node_or_null("/root/GameState")
    if gs == null or not ("shop_is_open" in gs) or not bool(gs.shop_is_open):
        return false
    # Don't interrupt if already actively working on a DIFFERENT real order.
    if _active_order != null and _active_action_id != "routine" and not _active_order.is_terminal():
        return false
    var my_id := get_instance_id()
    if _claimed_orders.has(order.order_id) and int(_claimed_orders[order.order_id]) != my_id:
        return false
    var is_laundry_staff := staff_role.to_lower().contains("laundry")
    var action := _decide_action_for_order(order, is_laundry_staff)
    if action.is_empty():
        return false
    var station := ShopNavigation.get_exact_station_for_order(order, _order_manager)
    if station.is_empty():
        return false
    _release_claimed_order()
    _claimed_orders[order.order_id] = my_id
    _active_order = order
    _active_action_id = str(action["action_id"])
    _active_payload = str(action["payload"])
    current_task_label = str(action["label"])
    _start_moving_to_station(station)
    return true

func set_movement_paused(paused: bool) -> void:
    movement_paused = paused
    if paused:
        velocity = Vector3.ZERO

func get_status_summary() -> String:
    return current_task_label

func _configure_label() -> void:
    if name_label == null:
        return
    var label_text := display_name
    if not staff_role.is_empty():
        label_text = "%s\n%s" % [display_name, staff_role] if not display_name.is_empty() else staff_role
    name_label.visible = show_name_label and not label_text.is_empty()
    name_label.text = label_text
    name_label.position = Vector3(0.0, target_height + 0.30, 0.0)

func _physics_process(delta: float) -> void:
    if movement_paused:
        velocity = Vector3.ZERO
        return

    # If doing a background routine chore and a real customer order needs help, switch immediately!
    if _active_action_id == "routine" and _order_manager != null and not _order_manager.active_orders.is_empty():
        if _try_claim_order_task():
            return

    match staff_state:
        StaffState.IDLE:
            velocity = velocity.move_toward(Vector3.ZERO, acceleration * delta)
            if anim_state != AnimState.IDLE:
                set_anim_state(AnimState.IDLE)
            _state_timer -= delta
            if _state_timer <= 0.0:
                _pick_next_task()
        StaffState.MOVING:
            _step_moving(delta)
        StaffState.WORKING:
            _step_working(delta)

func _pick_next_task() -> void:
    # 1. Prioritize real shop orders when the shop is open.
    if _try_claim_order_task():
        return

    # 2. Otherwise perform cozy shop-keeping routines so staff stay lively and helpful.
    var routine := _next_routine_task()
    if routine.is_empty():
        _state_timer = idle_cooldown
        return

    var station := _find_station_by_id(str(routine["station_id"]))
    if station.is_empty():
        _state_timer = idle_cooldown
        return

    _active_order = null
    _active_action_id = "routine"
    _active_payload = str(routine["icon"])
    current_task_label = str(routine["label"])
    _start_moving_to_station(station)

func _try_claim_order_task() -> bool:
    if _order_manager == null:
        return false
    var gs := get_node_or_null("/root/GameState")
    if gs == null or not ("shop_is_open" in gs) or not bool(gs.shop_is_open):
        return false

    var my_id := get_instance_id()
    var is_laundry_staff := staff_role.to_lower().contains("laundry")

    for order in _order_manager.active_orders:
        if order == null or order.is_terminal():
            continue
        if _claimed_orders.has(order.order_id) and int(_claimed_orders[order.order_id]) != my_id:
            continue

        var action := _decide_action_for_order(order, is_laundry_staff)
        if action.is_empty():
            continue

        var station := ShopNavigation.get_exact_station_for_order(order, _order_manager)
        if station.is_empty():
            continue

        _claimed_orders[order.order_id] = my_id
        _active_order = order
        _active_action_id = str(action["action_id"])
        _active_payload = str(action["payload"])
        current_task_label = str(action["label"])
        _start_moving_to_station(station)
        return true

    return false

func _decide_action_for_order(order: OrderData, is_laundry_staff: bool) -> Dictionary:
    # Laundry staff handles accepting laundry orders + washing, drying, and folding steps.
    if is_laundry_staff:
        if order.service_type != OrderData.ServiceType.LAUNDRY:
            return {}
        if order.state == OrderData.OrderState.NEW:
            return {"action_id": "accept", "payload": "", "label": "Taking Laundry"}
        if order.state == OrderData.OrderState.ACCEPTED or order.state == OrderData.OrderState.WAITING_FOR_STATION or order.state == OrderData.OrderState.IN_PROGRESS:
            match order.laundry_step:
                OrderData.LaundryStep.RECEIVE:
                    var ws := _order_manager.get_station_summary("washer")
                    if int(ws.get("free", 0)) > 0:
                        return {"action_id": "wash", "payload": "", "label": "Loading Washer"}
                OrderData.LaundryStep.WASH:
                    if order.step_timer_finished:
                        var ds := _order_manager.get_station_summary("dryer")
                        if int(ds.get("free", 0)) > 0:
                            return {"action_id": "dry", "payload": "", "label": "Moving to Dryer"}
                OrderData.LaundryStep.DRY:
                    if order.step_timer_finished:
                        return {"action_id": "fold", "payload": "", "label": "Folding Laundry"}
        return {}

    # Manager / Barista staff helps with new orders, café brewing/plating/toppings.
    if order.state == OrderData.OrderState.NEW:
        return {"action_id": "accept", "payload": "", "label": "Taking Order"}
    if order.service_type == OrderData.ServiceType.COFFEE and (order.state == OrderData.OrderState.ACCEPTED or order.state == OrderData.OrderState.WAITING_FOR_STATION or order.state == OrderData.OrderState.IN_PROGRESS):
        match order.coffee_step:
            OrderData.CoffeeStep.RECEIVE:
                var es := _order_manager.get_station_summary("espresso")
                if int(es.get("free", 0)) > 0:
                    return {"action_id": "brew", "payload": "", "label": "Prepping Café"}
            OrderData.CoffeeStep.ADD_TOPPING:
                if not order.required_topping.is_empty():
                    var top_label := "Adding Milk" if order.required_topping == "milk" else "Adding Ice"
                    return {"action_id": "topping", "payload": order.required_topping, "label": top_label}
    return {}

func _next_routine_task() -> Dictionary:
    var role_lc := staff_role.to_lower()
    var tasks: Array[Dictionary]
    if role_lc.contains("laundry"):
        tasks = [
            {"station_id": "washer_0", "label": "Checking Washer #1", "icon": "res://assets/ui/icons/washer.png"},
            {"station_id": "dryer_0", "label": "Checking Dryer #1", "icon": "res://assets/ui/icons/washer.png"},
            {"station_id": "folding_0", "label": "Folding Towels", "icon": "res://assets/ui/icons/folded_towel.png"},
            {"station_id": "ironing_board", "label": "Steaming Shirts", "icon": "res://assets/ui/icons/iron.png"},
        ]
    else:
        tasks = [
            {"station_id": "folding_1", "label": "Tidying Counter", "icon": "res://assets/ui/icons/parcel.png"},
            {"station_id": "espresso_0", "label": "Prepping Café", "icon": "res://assets/ui/icons/coffee.png"},
            {"station_id": "folding_0", "label": "Sorting Baskets", "icon": "res://assets/ui/icons/laundry_basket.png"},
        ]
    var item := tasks[_routine_index % tasks.size()]
    _routine_index += 1
    return item

func _start_moving_to_station(station: Dictionary) -> void:
    _target_station = station
    var base_pos: Vector3 = station["stand_pos"]
    var sid := str(station.get("id", ""))
    # Stand directly in front of individual machines/stations so staff visually work at the exact unit!
    var use_offset := not ShopNavigation.EXACT_STATION_SPOTS.has(sid)
    var raw_dest := base_pos + (_stand_offset if use_offset else Vector3.ZERO)
    var dest := Vector3(
        clampf(raw_dest.x, -ShopNavigation.SHOP_HALF_W + 0.45, ShopNavigation.SHOP_HALF_W - 0.45),
        0.0,
        clampf(raw_dest.z, ShopNavigation.SHOP_MIN_Z + 0.45, ShopNavigation.SHOP_MAX_Z - 0.45)
    )
    var map_rid := get_world_3d().navigation_map
    if NavigationServer3D.map_get_iteration_id(map_rid) > 0:
        var closest := NavigationServer3D.map_get_closest_point(map_rid, dest)
        if closest.length_squared() > 0.0001:
            dest = Vector3(closest.x, 0.0, closest.z)

    nav_agent.target_position = dest
    staff_state = StaffState.MOVING
    _stuck_timer = 0.0
    _last_progress_pos = global_position
    set_anim_state(AnimState.WALK)

func _step_moving(delta: float) -> void:
    # If working on an order that the player already completed/cancelled, abort gracefully.
    if _active_order != null and _active_order.is_terminal():
        _release_claimed_order()
        _return_to_idle(0.5)
        return

    var target_pos := nav_agent.target_position
    var dist := Vector2(global_position.x - target_pos.x, global_position.z - target_pos.z).length()
    if nav_agent.is_navigation_finished() or dist <= arrival_distance:
        _begin_working_at_station()
        return

    var next_pos := nav_agent.get_next_path_position()
    var move_dir := next_pos - global_position
    move_dir.y = 0.0
    if move_dir.length_squared() > 0.0004:
        move_dir = move_dir.normalized()
        velocity = velocity.move_toward(move_dir * move_speed, acceleration * delta)
        face_point(global_position + move_dir, delta * 10.0)
    else:
        velocity = Vector3.ZERO

    move_and_slide()
    global_position.x = clampf(global_position.x, -ShopNavigation.SHOP_HALF_W + 0.35, ShopNavigation.SHOP_HALF_W - 0.35)
    global_position.z = clampf(global_position.z, ShopNavigation.SHOP_MIN_Z + 0.35, ShopNavigation.SHOP_MAX_Z - 0.35)
    global_position.y = 0.0

    if global_position.distance_to(_last_progress_pos) > 0.10:
        _last_progress_pos = global_position
        _stuck_timer = 0.0
    else:
        _stuck_timer += delta
        if _stuck_timer >= 2.6:
            _begin_working_at_station()

func _begin_working_at_station() -> void:
    velocity = Vector3.ZERO
    if _target_station.has("look_at"):
        face_point(_target_station["look_at"], 1.0)
    staff_state = StaffState.WORKING
    set_anim_state(AnimState.WORK)

    var is_order_task := _active_order != null and _active_action_id != "routine"
    _state_timer = order_work_duration if is_order_task else routine_work_duration

    var icon_path := _icon_for_action(_active_action_id, _active_payload)
    show_reaction(current_task_label, icon_path, _state_timer)
    if str(_target_station.get("id", "")) == "ironing_board":
        var scene_root := get_tree().current_scene
        if scene_root != null:
            var fm := scene_root.get_node_or_null("FeedbackManager") as FeedbackManager
            if fm != null:
                fm.trigger_ironing_effect(_state_timer)

func _step_working(delta: float) -> void:
    if _target_station.has("look_at"):
        face_point(_target_station["look_at"], delta * 8.0)

    _state_timer -= delta
    if _state_timer > 0.0:
        return

    if _active_order != null and _order_manager != null and not _active_order.is_terminal():
        _execute_order_action(_active_order, _active_action_id, _active_payload)

    _release_claimed_order()
    _return_to_idle(idle_cooldown)

func _execute_order_action(order: OrderData, action_id: String, payload: String) -> void:
    var preferred_sid: String = str(_target_station.get("id", ""))
    match action_id:
        "accept":
            if order.state == OrderData.OrderState.NEW:
                _order_manager.accept_order(order)
        "wash":
            if order.laundry_step == OrderData.LaundryStep.RECEIVE:
                _order_manager.assign_washer(order, preferred_sid)
        "dry":
            if order.laundry_step == OrderData.LaundryStep.WASH and order.step_timer_finished:
                _order_manager.transfer_to_dryer(order, preferred_sid)
        "fold":
            if order.laundry_step == OrderData.LaundryStep.DRY and order.step_timer_finished:
                _order_manager.transfer_to_folding(order, preferred_sid)
        "brew":
            if order.coffee_step == OrderData.CoffeeStep.RECEIVE:
                _order_manager.start_coffee_brew(order, preferred_sid)
        "topping":
            if order.coffee_step == OrderData.CoffeeStep.ADD_TOPPING:
                _order_manager.apply_coffee_topping(order, payload)
        "serve":
            if order.state == OrderData.OrderState.READY_FOR_HANDOVER:
                _order_manager.serve_order(order)

func _return_to_idle(cooldown: float) -> void:
    _active_order = null
    _active_action_id = ""
    _active_payload = ""
    _target_station = {}
    staff_state = StaffState.IDLE
    _state_timer = cooldown
    current_task_label = "Ready on duty"
    set_anim_state(AnimState.IDLE)

func _release_claimed_order() -> void:
    if _active_order != null:
        var oid := _active_order.order_id
        if _claimed_orders.has(oid) and int(_claimed_orders[oid]) == get_instance_id():
            _claimed_orders.erase(oid)

func _find_station_by_id(station_id: String) -> Dictionary:
    return ShopNavigation.get_station_spot_by_id(station_id)

func _icon_for_action(action_id: String, payload: String) -> String:
    match action_id:
        "wash", "dry":
            return "res://assets/ui/icons/washer.png"
        "fold":
            return "res://assets/ui/icons/folded_towel.png"
        "brew", "topping":
            return "res://assets/ui/icons/coffee.png"
        "accept", "serve":
            return "res://assets/ui/icons/parcel.png"
        "routine":
            return payload if not payload.is_empty() else "res://assets/ui/icons/star.png"
        _:
            return "res://assets/ui/icons/star.png"
