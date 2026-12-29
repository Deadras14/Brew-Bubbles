class_name PlayerHelper
extends CharacterActor

## Player-controlled shop helper with tap/click-to-move navigation,
## destination marker, station arrival + short work animation, unreachable target handling,
## app pause/resume safety, and visual-only CarrySocket demonstration.

signal destination_reached(world_pos: Vector3)
signal target_unreachable(world_pos: Vector3)
signal station_interaction_started(station_id: String)
signal station_interaction_completed(station_id: String)

enum HelperState {
    IDLE,
    MOVING,
    WORKING,
}

@export var move_speed: float = 4.2
@export var acceleration: float = 18.0
@export var arrival_distance: float = 0.34
@export var work_duration: float = 1.10
@export var stuck_timeout: float = 2.5

var helper_state: HelperState = HelperState.IDLE
var movement_paused: bool = false
var demo_carry_mode: int = 0 # 0 = none, 1 = basket (visual demo), 2 = cup (visual demo)

var _target_station: Dictionary = {}
var _work_timer: float = 0.0
var _stuck_timer: float = 0.0
var _last_progress_pos: Vector3 = Vector3.ZERO
var _marker: MeshInstance3D = null
var _pending_reach_check: bool = false
var _manual_input_vec: Vector2 = Vector2.ZERO
var _manual_camera: Camera3D = null

func _ready() -> void:
    super._ready()
    nav_agent.path_desired_distance = 0.28
    nav_agent.target_desired_distance = arrival_distance
    nav_agent.radius = 0.34
    _build_destination_marker()

func set_manual_move_input(input_vec: Vector2, cam: Camera3D = null) -> void:
    _manual_input_vec = input_vec.limit_length(1.0)
    _manual_camera = cam
    if _manual_input_vec.length_squared() > 0.001:
        # Cancel any automated tap-to-move target cleanly when manual joystick/keyboard input begins.
        _target_station = {}
        _hide_marker()

func _physics_process(delta: float) -> void:
    if movement_paused:
        velocity = Vector3.ZERO
        return

    if _manual_input_vec.length_squared() > 0.001:
        _step_manual_move(delta)
        return

    match helper_state:
        HelperState.MOVING:
            _step_moving(delta)
        HelperState.WORKING:
            _step_working(delta)
        HelperState.IDLE:
            velocity = velocity.move_toward(Vector3.ZERO, acceleration * delta)
            if demo_carry_mode == 0 and anim_state == AnimState.WALK:
                set_anim_state(AnimState.IDLE)

func _step_manual_move(delta: float) -> void:
    # Camera-relative horizontal floor movement (projected onto XZ plane, normalized diagonals).
    var cam_right := Vector3.RIGHT
    var cam_forward := Vector3.FORWARD
    if _manual_camera != null:
        var b := _manual_camera.global_transform.basis
        cam_right = Vector3(b.x.x, 0.0, b.x.z).normalized()
        cam_forward = Vector3(-b.z.x, 0.0, -b.z.z).normalized()
    var world_dir := (cam_right * _manual_input_vec.x) + (cam_forward * -_manual_input_vec.y)
    world_dir.y = 0.0
    var mag := minf(_manual_input_vec.length(), 1.0)
    if world_dir.length_squared() > 0.0004:
        world_dir = world_dir.normalized()
        var desired_vel := world_dir * (move_speed * mag)
        velocity = velocity.move_toward(desired_vel, acceleration * delta)
        face_point(global_position + world_dir, delta * 14.0)
        helper_state = HelperState.IDLE
        if demo_carry_mode == 0:
            set_anim_state(AnimState.WALK)
    else:
        velocity = Vector3.ZERO
    move_and_slide()
    global_position.x = clampf(global_position.x, -ShopNavigation.SHOP_HALF_W + 0.35, ShopNavigation.SHOP_HALF_W - 0.35)
    global_position.z = clampf(global_position.z, ShopNavigation.SHOP_MIN_Z + 0.35, ShopNavigation.SHOP_MAX_Z - 0.35)
    global_position.y = 0.0

func set_movement_paused(paused: bool) -> void:
    movement_paused = paused
    if paused:
        velocity = Vector3.ZERO

func perform_work_action(look_target: Vector3, label_text: String = "", icon_path: String = "res://assets/ui/icons/star.png", duration: float = -1.0) -> void:
    if movement_paused:
        return
    velocity = Vector3.ZERO
    _hide_marker()
    face_point(look_target, 1.0)
    helper_state = HelperState.WORKING
    _work_timer = duration if duration > 0.0 else work_duration
    set_anim_state(AnimState.WORK)
    if not label_text.is_empty():
        show_reaction(label_text, icon_path, _work_timer)

func cycle_demo_carry_prop() -> String:
    # Visual demonstration only (no inventory or order logic in Phase 3).
    demo_carry_mode = (demo_carry_mode + 1) % 3
    if demo_carry_mode == 1:
        set_anim_state(AnimState.CARRY_BASKET)
        show_reaction("Carry Basket (Demo)", "res://assets/ui/icons/laundry_basket.png", 1.8)
        return "basket"
    elif demo_carry_mode == 2:
        set_anim_state(AnimState.CARRY_CUP)
        show_reaction("Carry Cup (Demo)", "res://assets/ui/icons/coffee.png", 1.8)
        return "cup"
    set_anim_state(AnimState.IDLE if helper_state == HelperState.IDLE else AnimState.WALK)
    return "none"

func command_move_to(world_pos: Vector3, station: Dictionary = {}) -> void:
    if movement_paused:
        return
    _target_station = station
    var dest := Vector3(world_pos.x, 0.0, world_pos.z)
    if not station.is_empty():
        dest = station["stand_pos"]

    # Reject obviously out-of-bounds targets cleanly before moving.
    if absf(dest.x) > ShopNavigation.SHOP_HALF_W or dest.z < ShopNavigation.SHOP_MIN_Z or dest.z > ShopNavigation.SHOP_MAX_Z:
        _handle_unreachable(dest)
        return

    # Check reachability cleanly against the baked navigation map (once synced).
    var map_rid := get_world_3d().navigation_map
    if NavigationServer3D.map_get_iteration_id(map_rid) > 0:
        var closest := NavigationServer3D.map_get_closest_point(map_rid, dest)
        if closest.length_squared() > 0.0001:
            var horiz_err := Vector2(closest.x - dest.x, closest.z - dest.z).length()
            if horiz_err > 1.25:
                _handle_unreachable(dest)
                return
            dest = Vector3(closest.x, 0.0, closest.z)

    nav_agent.target_position = dest
    helper_state = HelperState.MOVING
    _pending_reach_check = false
    _stuck_timer = 0.0
    _last_progress_pos = global_position
    if demo_carry_mode == 0:
        set_anim_state(AnimState.WALK)
    _show_marker(dest)

func _step_moving(delta: float) -> void:
    var next_pos := nav_agent.get_next_path_position()
    if _pending_reach_check:
        _pending_reach_check = false
        if not nav_agent.is_target_reachable():
            _handle_unreachable(nav_agent.target_position)
            return

    var target_pos := nav_agent.target_position
    var dist_to_target := Vector2(global_position.x - target_pos.x, global_position.z - target_pos.z).length()

    if nav_agent.is_navigation_finished() or dist_to_target <= arrival_distance:
        _on_arrived()
        return

    var move_dir := next_pos - global_position
    move_dir.y = 0.0
    if move_dir.length_squared() > 0.0004:
        move_dir = move_dir.normalized()
        var desired_vel := move_dir * move_speed
        velocity = velocity.move_toward(desired_vel, acceleration * delta)
        face_point(global_position + move_dir, delta * 12.0)
    else:
        velocity = Vector3.ZERO

    move_and_slide()
    global_position.y = 0.0

    # Stuck protection so the helper never jitters indefinitely against a corner.
    if global_position.distance_to(_last_progress_pos) > 0.12:
        _last_progress_pos = global_position
        _stuck_timer = 0.0
    else:
        _stuck_timer += delta
        if _stuck_timer >= stuck_timeout:
            _on_arrived()

func _handle_unreachable(dest: Vector3) -> void:
    velocity = Vector3.ZERO
    _target_station = {}
    helper_state = HelperState.IDLE
    _hide_marker()
    if demo_carry_mode == 0:
        set_anim_state(AnimState.IDLE)
    show_reaction("Can't reach there", "res://assets/ui/icons/clock.png", 1.6)
    target_unreachable.emit(dest)

func _on_arrived() -> void:
    velocity = Vector3.ZERO
    _hide_marker()
    if not _target_station.is_empty():
        var look_target: Vector3 = _target_station["look_at"]
        face_point(look_target, 1.0)
        helper_state = HelperState.WORKING
        _work_timer = work_duration
        set_anim_state(AnimState.WORK)
        var st_id: String = _target_station["id"]
        var st_label: String = _target_station["label"]
        show_reaction(st_label, "res://assets/ui/icons/star.png", work_duration)
        station_interaction_started.emit(st_id)
    else:
        helper_state = HelperState.IDLE
        if demo_carry_mode == 0:
            set_anim_state(AnimState.IDLE)
        destination_reached.emit(global_position)

func _step_working(delta: float) -> void:
    _work_timer -= delta
    if _work_timer <= 0.0:
        var finished_id: String = _target_station.get("id", "")
        _target_station = {}
        helper_state = HelperState.IDLE
        if demo_carry_mode == 1:
            set_anim_state(AnimState.CARRY_BASKET)
        elif demo_carry_mode == 2:
            set_anim_state(AnimState.CARRY_CUP)
        else:
            set_anim_state(AnimState.IDLE)
        if not finished_id.is_empty():
            station_interaction_completed.emit(finished_id)

func _build_destination_marker() -> void:
    _marker = MeshInstance3D.new()
    _marker.name = "DestinationMarker"
    var ring := TorusMesh.new()
    ring.inner_radius = 0.28
    ring.outer_radius = 0.42
    _marker.mesh = ring
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("#4aa088")
    mat.emission_enabled = true
    mat.emission = Color("#58b99d")
    mat.emission_energy_multiplier = 0.45
    mat.roughness = 0.5
    _marker.material_override = mat
    _marker.visible = false
    _marker.top_level = true
    add_child(_marker)

func _show_marker(at: Vector3) -> void:
    if _marker != null:
        _marker.global_position = Vector3(at.x, 0.04, at.z)
        _marker.visible = true

func _hide_marker() -> void:
    if _marker != null:
        _marker.visible = false
