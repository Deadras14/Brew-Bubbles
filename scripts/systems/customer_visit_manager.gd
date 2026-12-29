class_name CustomerVisitManager
extends Node

## Manages customer spawning, queue slot reservation, café seating,
## visit progression, and clean exit removal (Phase 3 — no orders/economy yet).

signal customer_spawned(customer: CustomerActor)
signal customer_ready_to_order(customer: CustomerActor)
signal customer_exited(customer: CustomerActor, happy: bool)

const CUSTOMER_SCENE: PackedScene = preload("res://scenes/characters/Customer.tscn")

const ENTRANCE_POS := Vector3(-7.15, 0.0, 0.65)
const COUNTER_LOOK_TARGET := Vector3(-4.20, 0.8, 2.55)
const PICKUP_POS := Vector3(-3.05, 0.0, 3.65)

# 5 spaced queue slots in front of the coffee/service counter (no stacking).
const QUEUE_SLOTS: Array[Vector3] = [
    Vector3(-4.20, 0.0, 3.65),
    Vector3(-3.15, 0.0, 4.10),
    Vector3(-2.05, 0.0, 4.10),
    Vector3(-0.95, 0.0, 4.10),
    Vector3(-5.25, 0.0, 3.85),
]

# 10 real chairs: 4 café bistro chairs + 2 right-side laundry chairs + 4 front lounge chairs.
const SEAT_SLOTS: Array[Dictionary] = [
    {"pos": Vector3(-7.05, 0.0, -0.95), "look": Vector3(-6.15, 0.8, -0.95), "seated": true},
    {"pos": Vector3(-5.25, 0.0, -0.95), "look": Vector3(-6.15, 0.8, -0.95), "seated": true},
    {"pos": Vector3(-7.05, 0.0, -2.55), "look": Vector3(-6.15, 0.8, -2.55), "seated": true},
    {"pos": Vector3(-5.25, 0.0, -2.55), "look": Vector3(-6.15, 0.8, -2.55), "seated": true},
    {"pos": Vector3(6.65, 0.0, 2.15), "look": Vector3(4.35, 0.8, 2.55), "seated": true},
    {"pos": Vector3(6.65, 0.0, 3.10), "look": Vector3(4.35, 0.8, 2.55), "seated": true},
    {"pos": Vector3(1.10, 0.0, 4.55), "look": Vector3(1.10, 0.8, 2.00), "seated": true},
    {"pos": Vector3(2.35, 0.0, 4.55), "look": Vector3(2.35, 0.8, 2.00), "seated": true},
    {"pos": Vector3(3.60, 0.0, 4.55), "look": Vector3(3.60, 0.8, 2.00), "seated": true},
    {"pos": Vector3(4.85, 0.0, 4.55), "look": Vector3(4.85, 0.8, 2.00), "seated": true},
]

@export var min_arrival_interval: float = 2.4
@export var max_arrival_interval: float = 4.2
@export var max_active_customers: int = 10
@export var max_queue_size: int = 5
@export var default_wait_duration: float = 5.5
@export var auto_advance_visits: bool = true
@export var order_driven_mode: bool = false
@export var use_deterministic_seed: bool = true
@export var deterministic_seed: int = 202603

var shop_is_open: bool = false
var spawning_paused: bool = false
var active_customers: Array[CustomerActor] = []
var completed_visits_count: int = 0

var _characters_parent: Node3D = null
var _profiles: Array[CustomerProfile] = []
var _rng := RandomNumberGenerator.new()
var _next_profile_idx: int = 0
var _spawn_timer: float = 1.5
var _queue_occupants: Array = []
var _seat_occupants: Array = []
var _ordering_timers: Dictionary = {}
var _waiting_timers: Dictionary = {}

func setup(characters_root: Node3D) -> void:
    _characters_parent = characters_root
    _profiles = CustomerProfile.create_starter_cast()
    _reset_slot_arrays()
    if use_deterministic_seed:
        _rng.seed = deterministic_seed
    else:
        _rng.randomize()

func _reset_slot_arrays() -> void:
    _queue_occupants.resize(QUEUE_SLOTS.size())
    _queue_occupants.fill(null)
    _seat_occupants.resize(SEAT_SLOTS.size())
    _seat_occupants.fill(null)

func set_shop_open(is_open: bool) -> void:
    shop_is_open = is_open
    if shop_is_open and active_customers.is_empty():
        _spawn_timer = 0.4

func set_spawning_paused(paused: bool) -> void:
    spawning_paused = paused

func reset_queue() -> void:
    for i in range(_queue_occupants.size()):
        var c = _queue_occupants[i]
        if c != null and is_instance_valid(c):
            (c as CustomerActor).leave_due_to_patience()
        _queue_occupants[i] = null

func get_customer_states_summary() -> String:
    if active_customers.is_empty():
        return "No active customers."
    var lines: PackedStringArray = PackedStringArray()
    for c in active_customers:
        if is_instance_valid(c):
            lines.append("%s: %s (q=%d, seat=%d)" % [c.display_name, c.get_state_name(), c.queue_slot_index, c.seat_slot_index])
    return "\n".join(lines)

func _process(delta: float) -> void:
    if spawning_paused:
        return
    if shop_is_open and active_customers.size() < max_active_customers:
        _spawn_timer -= delta
        if _spawn_timer <= 0.0:
            spawn_next_customer()
            _spawn_timer = _rng.randf_range(min_arrival_interval, max_arrival_interval)

    if auto_advance_visits:
        _tick_visit_progression(delta)

func spawn_next_customer() -> CustomerActor:
    if _characters_parent == null or _profiles.is_empty():
        return null
    var slot_idx := _find_free_queue_slot()
    if slot_idx == -1:
        return null

    var profile := _profiles[_next_profile_idx % _profiles.size()]
    _next_profile_idx += 1

    var customer := CUSTOMER_SCENE.instantiate() as CustomerActor
    # Apply the selected profile before the node enters the tree. CharacterActor
    # will therefore load the correct GLB once in _ready(), instead of briefly
    # rendering Customer.tscn's default Mina model before replacing it.
    customer.apply_profile(profile)
    _characters_parent.add_child(customer)
    customer.reached_queue_front.connect(_on_customer_reached_queue_front)
    customer.visit_completed.connect(_on_customer_visit_completed)

    _queue_occupants[slot_idx] = customer
    active_customers.append(customer)
    customer.begin_visit(ENTRANCE_POS, QUEUE_SLOTS[slot_idx], COUNTER_LOOK_TARGET, slot_idx)
    customer_spawned.emit(customer)
    return customer

func spawn_queue_batch(count: int = 3) -> int:
    var spawned := 0
    for _i in range(count):
        if spawn_next_customer() != null:
            spawned += 1
    return spawned

func advance_waiting_customers() -> void:
    for c in active_customers:
        if not is_instance_valid(c):
            continue
        if c.visit_state == CustomerActor.VisitState.ORDERING:
            _move_customer_from_queue_to_wait(c)
        elif c.visit_state == CustomerActor.VisitState.WAITING_SEATED or c.visit_state == CustomerActor.VisitState.GENTLE_REMINDER:
            _send_customer_to_pickup(c)

func trigger_patience_exit_on_one() -> bool:
    for c in active_customers:
        if not is_instance_valid(c):
            continue
        if c.visit_state != CustomerActor.VisitState.LEAVING_HAPPILY and c.visit_state != CustomerActor.VisitState.LEAVING_PATIENCE_EXPIRED:
            _release_all_slots(c)
            c.leave_due_to_patience()
            return true
    return false

func clear_all_customers() -> void:
    for c in active_customers.duplicate():
        if is_instance_valid(c):
            c.queue_free()
    active_customers.clear()
    _reset_slot_arrays()
    _ordering_timers.clear()
    _waiting_timers.clear()

func get_queue_count() -> int:
    var n := 0
    for occ in _queue_occupants:
        if occ != null and is_instance_valid(occ):
            n += 1
    return n

func get_seated_count() -> int:
    var n := 0
    for occ in _seat_occupants:
        if occ != null and is_instance_valid(occ):
            n += 1
    return n

func _on_customer_reached_queue_front(customer: CustomerActor) -> void:
    if order_driven_mode:
        customer_ready_to_order.emit(customer)
        _ordering_timers[customer] = 1.2
    else:
        _ordering_timers[customer] = 2.0

func complete_customer_by_id(customer_id: String, happy: bool) -> void:
    for c in active_customers:
        if is_instance_valid(c) and c.variant_id == customer_id:
            if happy:
                _send_customer_to_pickup(c)
            else:
                _release_all_slots(c)
                c.leave_due_to_patience()
            return

func _tick_visit_progression(delta: float) -> void:
    for c in _ordering_timers.keys():
        if not is_instance_valid(c):
            _ordering_timers.erase(c)
            continue
        _ordering_timers[c] = float(_ordering_timers[c]) - delta
        if float(_ordering_timers[c]) <= 0.0:
            _ordering_timers.erase(c)
            if c.visit_state == CustomerActor.VisitState.ORDERING:
                _move_customer_from_queue_to_wait(c)

    for c in _waiting_timers.keys():
        if not is_instance_valid(c):
            _waiting_timers.erase(c)
            continue
        # In order-driven gameplay, an accepted customer must remain until
        # OrderManager resolves every linked laundry/coffee service.
        # The generic demo-visit timer must never cancel active orders.
        if order_driven_mode:
            _waiting_timers.erase(c)
            continue
        _waiting_timers[c] = float(_waiting_timers[c]) - delta
        if float(_waiting_timers[c]) <= 0.0:
            _waiting_timers.erase(c)
            if c.visit_state == CustomerActor.VisitState.WAITING_SEATED or c.visit_state == CustomerActor.VisitState.GENTLE_REMINDER:
                _send_customer_to_pickup(c)

func _move_customer_from_queue_to_wait(customer: CustomerActor) -> void:
    var seat_idx := _find_free_seat_slot()
    if seat_idx == -1:
        _ordering_timers[customer] = 1.5
        return

    _release_queue_slot(customer)
    _seat_occupants[seat_idx] = customer
    var spot: Dictionary = SEAT_SLOTS[seat_idx]
    customer.send_to_waiting_spot(spot["pos"], spot["look"], spot["seated"], seat_idx)
    if not order_driven_mode:
        _waiting_timers[customer] = default_wait_duration
    _compact_queue()

func _send_customer_to_pickup(customer: CustomerActor) -> void:
    _release_seat_slot(customer)
    var is_combo := (customer.profile != null and customer.profile.preferred_service == "combo")
    customer.receive_service_and_leave(PICKUP_POS, COUNTER_LOOK_TARGET, is_combo)

func _on_customer_visit_completed(customer: CustomerActor, happy: bool) -> void:
    _release_all_slots(customer)
    _ordering_timers.erase(customer)
    _waiting_timers.erase(customer)
    active_customers.erase(customer)
    completed_visits_count += 1
    customer_exited.emit(customer, happy)
    customer.queue_free()

func _find_free_queue_slot() -> int:
    for i in range(_queue_occupants.size()):
        if _queue_occupants[i] == null or not is_instance_valid(_queue_occupants[i]):
            return i
    return -1

func _find_free_seat_slot() -> int:
    for i in range(_seat_occupants.size()):
        if _seat_occupants[i] == null or not is_instance_valid(_seat_occupants[i]):
            return i
    return -1

func _release_queue_slot(customer: CustomerActor) -> void:
    for i in range(_queue_occupants.size()):
        if _queue_occupants[i] == customer:
            _queue_occupants[i] = null
    customer.queue_slot_index = -1

func _release_seat_slot(customer: CustomerActor) -> void:
    for i in range(_seat_occupants.size()):
        if _seat_occupants[i] == customer:
            _seat_occupants[i] = null
    customer.seat_slot_index = -1

func _release_all_slots(customer: CustomerActor) -> void:
    _release_queue_slot(customer)
    _release_seat_slot(customer)
    _compact_queue()

func _compact_queue() -> void:
    var remaining: Array[CustomerActor] = []
    for i in range(_queue_occupants.size()):
        var occ = _queue_occupants[i]
        if occ != null and is_instance_valid(occ):
            remaining.append(occ as CustomerActor)
        _queue_occupants[i] = null
    for i in range(remaining.size()):
        var c := remaining[i]
        _queue_occupants[i] = c
        if c.queue_slot_index != i:
            c.move_to_queue_slot(QUEUE_SLOTS[i], COUNTER_LOOK_TARGET, i)
