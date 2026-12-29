class_name CustomerActor
extends CharacterActor

## Neighbourhood customer actor with a complete Phase 3 visit state machine:
## ENTERING -> QUEUEING -> ORDERING -> WAITING_SEATED -> (GENTLE_REMINDER)
## -> RECEIVING_SERVICE / COMPLETED_COMBO -> LEAVING_HAPPILY (or LEAVING_PATIENCE_EXPIRED).
## Uses NavigationAgent3D + stuck recovery; no orders or economy simulation yet.

signal state_changed(customer: CustomerActor, new_state: VisitState)
signal reached_queue_front(customer: CustomerActor)
signal visit_completed(customer: CustomerActor, happy: bool)

enum VisitState {
    IDLE,
    ENTERING,
    QUEUEING,
    ORDERING,
    WAITING_SEATED,
    GENTLE_REMINDER,
    RECEIVING_SERVICE,
    COMPLETED_COMBO,
    LEAVING_HAPPILY,
    LEAVING_PATIENCE_EXPIRED,
}

const SAFE_RECOVERY_HUB := Vector3(-1.2, 0.0, 1.5)
const ICON_HEART := "res://assets/ui/icons/heart.png"
const ICON_COFFEE := "res://assets/ui/icons/coffee.png"
const ICON_WASHER := "res://assets/ui/icons/washer.png"
const ICON_BASKET := "res://assets/ui/icons/laundry_basket.png"
const ICON_CLOCK := "res://assets/ui/icons/clock.png"
const ICON_STAR := "res://assets/ui/icons/star.png"

@export var variant_id: String = ""
@export var queue_slot_index: int = -1
@export var walk_speed: float = 2.65
@export var stuck_timeout: float = 3.0

var profile: CustomerProfile = null
var visit_state: VisitState = VisitState.IDLE
var seat_slot_index: int = -1
var is_seated_at_cafe: bool = false
var order_driven_mode: bool = false

var _move_target: Vector3 = Vector3.ZERO
var _face_target: Vector3 = Vector3.ZERO
var _is_moving: bool = false
var _state_timer: float = 0.0
var _patience_elapsed: float = 0.0
var _stuck_timer: float = 0.0
var _recovery_used: bool = false
var _last_progress_pos: Vector3 = Vector3.ZERO
var _exit_point: Vector3 = Vector3(-7.15, 0.0, 0.65)
var _on_arrival_callback: Callable = Callable()

# Persistent floating 2D speech-bubble Order Request & Patience Bar above the customer's head.
# Rendered on CanvasLayer (layer = 5, below ShopHUD at layer = 10) with MOUSE_FILTER_IGNORE
# so it stays razor-sharp, rounded, never clips text, never z-fights in 3D, and never blocks clicks.
var _bubble_layer: CanvasLayer = null
var _bubble_anchor: Control = null
var _bubble_card: PanelContainer = null
var _bubble_icon_badge: PanelContainer = null
var _bubble_icon_style: StyleBoxFlat = null
var _bubble_icon: TextureRect = null
var _bubble_label: Label = null
var _bubble_time_label: Label = null
var _bubble_bar: ProgressBar = null
var _bubble_bar_fill: StyleBoxFlat = null
var _bubble_tail: Polygon2D = null
var _bubble_tail_border: Polygon2D = null
var _order_bubble_active: bool = false

func _ensure_order_bubble() -> void:
    if _bubble_layer != null and is_instance_valid(_bubble_layer):
        return

    _bubble_layer = CanvasLayer.new()
    _bubble_layer.name = "CustomerBubbleLayer"
    _bubble_layer.layer = 5
    add_child(_bubble_layer)

    _bubble_anchor = Control.new()
    _bubble_anchor.name = "OrderRequestBubble"
    _bubble_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bubble_anchor.visible = false
    _bubble_layer.add_child(_bubble_anchor)

    # Outer tan speech-bubble pointer tail + inner cream triangle
    _bubble_tail_border = Polygon2D.new()
    _bubble_tail_border.color = Color("#c4a67a")
    _bubble_tail_border.polygon = PackedVector2Array([Vector2(-8, -2), Vector2(8, -2), Vector2(0, 9)])
    _bubble_anchor.add_child(_bubble_tail_border)

    _bubble_tail = Polygon2D.new()
    _bubble_tail.color = Color("#fffaf0")
    _bubble_tail.polygon = PackedVector2Array([Vector2(-6, -3), Vector2(6, -3), Vector2(0, 6)])
    _bubble_anchor.add_child(_bubble_tail)

    # Rounded cozy cream speech bubble card
    _bubble_card = PanelContainer.new()
    _bubble_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var card_style := StyleBoxFlat.new()
    card_style.bg_color = Color("#fffaf0")
    card_style.border_color = Color("#c4a67a")
    card_style.set_border_width_all(2)
    card_style.set_corner_radius_all(16)
    card_style.content_margin_left = 8
    card_style.content_margin_right = 10
    card_style.content_margin_top = 6
    card_style.content_margin_bottom = 6
    card_style.shadow_color = Color(0.22, 0.16, 0.10, 0.16)
    card_style.shadow_size = 4
    card_style.shadow_offset = Vector2(0, 2)
    _bubble_card.add_theme_stylebox_override("panel", card_style)
    _bubble_anchor.add_child(_bubble_card)

    var hbox := HBoxContainer.new()
    hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hbox.add_theme_constant_override("separation", 7)
    hbox.alignment = BoxContainer.ALIGNMENT_CENTER
    _bubble_card.add_child(hbox)

    # Circular pastel icon badge on the left
    _bubble_icon_badge = PanelContainer.new()
    _bubble_icon_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bubble_icon_badge.custom_minimum_size = Vector2(28, 28)
    _bubble_icon_style = StyleBoxFlat.new()
    _bubble_icon_style.bg_color = Color("#e3f4ee")
    _bubble_icon_style.set_corner_radius_all(14)
    _bubble_icon_style.content_margin_left = 4
    _bubble_icon_style.content_margin_right = 4
    _bubble_icon_style.content_margin_top = 4
    _bubble_icon_style.content_margin_bottom = 4
    _bubble_icon_badge.add_theme_stylebox_override("panel", _bubble_icon_style)
    hbox.add_child(_bubble_icon_badge)

    _bubble_icon = TextureRect.new()
    _bubble_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bubble_icon.custom_minimum_size = Vector2(20, 20)
    _bubble_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _bubble_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _bubble_icon_badge.add_child(_bubble_icon)

    # Right column: concise order label + seconds on top, rounded patience bar below
    var vbox := VBoxContainer.new()
    vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vbox.add_theme_constant_override("separation", 3)
    hbox.add_child(vbox)

    var top_row := HBoxContainer.new()
    top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_row.add_theme_constant_override("separation", 6)
    vbox.add_child(top_row)

    _bubble_label = Label.new()
    _bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bubble_label.add_theme_font_size_override("font_size", 12)
    _bubble_label.add_theme_color_override("font_color", Color("#2f4a45"))
    top_row.add_child(_bubble_label)

    _bubble_time_label = Label.new()
    _bubble_time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bubble_time_label.add_theme_font_size_override("font_size", 11)
    _bubble_time_label.add_theme_color_override("font_color", Color("#7c6a55"))
    top_row.add_child(_bubble_time_label)

    _bubble_bar = ProgressBar.new()
    _bubble_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bubble_bar.custom_minimum_size = Vector2(88, 6)
    _bubble_bar.show_percentage = false
    _bubble_bar.min_value = 0.0
    _bubble_bar.max_value = 100.0
    _bubble_bar.value = 100.0

    var track_style := StyleBoxFlat.new()
    track_style.bg_color = Color("#e7dfd0")
    track_style.set_corner_radius_all(3)
    _bubble_bar.add_theme_stylebox_override("background", track_style)

    _bubble_bar_fill = StyleBoxFlat.new()
    _bubble_bar_fill.bg_color = Color("#56b38b")
    _bubble_bar_fill.set_corner_radius_all(3)
    _bubble_bar.add_theme_stylebox_override("fill", _bubble_bar_fill)
    vbox.add_child(_bubble_bar)

func _update_order_bubble_screen_position() -> void:
    if not _order_bubble_active or _bubble_anchor == null or not is_instance_valid(_bubble_anchor):
        return
    var vp := get_viewport()
    if vp == null:
        return
    var cam := vp.get_camera_3d()
    if cam == null:
        _bubble_anchor.visible = false
        return
    var head_world := global_position + Vector3(0.0, target_height + 0.42, 0.0)
    if cam.is_position_behind(head_world):
        _bubble_anchor.visible = false
        return
    var screen_pt := cam.unproject_position(head_world)
    var canvas_pt := _bubble_layer.get_final_transform().affine_inverse() * screen_pt
    _bubble_anchor.visible = true
    _bubble_anchor.position = canvas_pt
    if _bubble_card != null:
        var card_size := _bubble_card.get_combined_minimum_size()
        _bubble_card.size = card_size
        _bubble_card.position = Vector2(-card_size.x * 0.5, -card_size.y - 7.0)
    if _bubble_tail_border != null:
        _bubble_tail_border.position = Vector2(0.0, -7.0)
    if _bubble_tail != null:
        _bubble_tail.position = Vector2(0.0, -7.0)

func show_reaction(text_value: String, icon_path: String = "", duration: float = 2.2) -> void:
    # Do not stack a 3D reaction icon on top of an active 2D order speech bubble.
    if _order_bubble_active:
        return
    super.show_reaction(text_value, icon_path, duration)

func _process(delta: float) -> void:
    super._process(delta)
    if _order_bubble_active:
        _update_order_bubble_screen_position()

func set_order_bubble(service_kind: String, request_title: String, patience_ratio: float, seconds_left: float) -> void:
    _ensure_order_bubble()
    _order_bubble_active = true
    # Hide any temporary 3D reaction icon/label so it never collides with the crisp 2D speech bubble.
    hide_reaction()

    var icon_path := ICON_BASKET
    var badge_color := Color("#e3f4ee")
    if service_kind == "coffee":
        icon_path = ICON_COFFEE
        badge_color = Color("#f6ebe0")
    elif service_kind == "combo":
        icon_path = ICON_STAR
        badge_color = Color("#fdf2d6")
    if ResourceLoader.exists(icon_path):
        _bubble_icon.texture = load(icon_path) as Texture2D
    if _bubble_icon_style != null:
        _bubble_icon_style.bg_color = badge_color

    var short_name := request_title
    if short_name.length() > 14:
        if service_kind == "combo":
            short_name = "Laundry+Kape"
        elif service_kind == "laundry":
            short_name = "Laundry"
        else:
            short_name = "Kape"
    _bubble_label.text = short_name
    _bubble_time_label.text = "%ds" % int(ceilf(maxf(0.0, seconds_left)))

    var r := clampf(patience_ratio, 0.0, 1.0)
    _bubble_bar.value = r * 100.0
    if r > 0.5:
        _bubble_bar_fill.bg_color = Color("#56b38b")
        _bubble_time_label.add_theme_color_override("font_color", Color("#5e766b"))
    elif r > 0.25:
        _bubble_bar_fill.bg_color = Color("#e7b249")
        _bubble_time_label.add_theme_color_override("font_color", Color("#a67624"))
    else:
        _bubble_bar_fill.bg_color = Color("#dc6b5e")
        _bubble_time_label.add_theme_color_override("font_color", Color("#c24c41"))

    _update_order_bubble_screen_position()

func clear_order_bubble() -> void:
    _order_bubble_active = false
    if _bubble_anchor != null and is_instance_valid(_bubble_anchor):
        _bubble_anchor.visible = false

func _ready() -> void:
    super._ready()
    nav_agent.path_desired_distance = 0.30
    nav_agent.target_desired_distance = 0.36
    nav_agent.radius = 0.34
    # Customers don't collide with each other's capsules hard enough to deadlock;
    # queue and seat slot reservation prevents stacking.
    collision_layer = 2
    collision_mask = 1

func apply_profile(new_profile: CustomerProfile) -> void:
    profile = new_profile
    variant_id = new_profile.profile_id
    set_character(new_profile.model_path, new_profile.display_name, new_profile.target_height, false, new_profile.outfit_tint)

func begin_visit(entrance_pos: Vector3, first_queue_pos: Vector3, look_target: Vector3, queue_idx: int) -> void:
    _exit_point = entrance_pos
    global_position = entrance_pos
    queue_slot_index = queue_idx
    _patience_elapsed = 0.0
    _recovery_used = false
    _set_visit_state(VisitState.ENTERING)
    var intro_icon := ICON_COFFEE if (profile != null and profile.preferred_service == "coffee") else ICON_WASHER
    show_reaction("Hi!", intro_icon, 2.0)
    _walk_to(first_queue_pos, look_target, func() -> void:
        _set_visit_state(VisitState.QUEUEING)
        set_anim_state(AnimState.WAITING)
        if queue_slot_index == 0:
            _begin_ordering()
    )

func move_to_queue_slot(slot_pos: Vector3, look_target: Vector3, new_slot_idx: int) -> void:
    queue_slot_index = new_slot_idx
    if visit_state != VisitState.ENTERING and visit_state != VisitState.QUEUEING:
        return
    _walk_to(slot_pos, look_target, func() -> void:
        _set_visit_state(VisitState.QUEUEING)
        set_anim_state(AnimState.WAITING)
        if queue_slot_index == 0:
            _begin_ordering()
    )

func send_to_waiting_spot(spot_pos: Vector3, look_target: Vector3, seated: bool, slot_idx: int) -> void:
    seat_slot_index = slot_idx
    is_seated_at_cafe = seated
    _patience_elapsed = 0.0
    _walk_to(spot_pos, look_target, func() -> void:
        _set_visit_state(VisitState.WAITING_SEATED)
        set_anim_state(AnimState.SIT if is_seated_at_cafe else AnimState.WAITING)
        show_reaction("Comfy!" if is_seated_at_cafe else "Waiting...", ICON_COFFEE if is_seated_at_cafe else ICON_CLOCK, 2.0)
    )

func receive_service_and_leave(pickup_pos: Vector3, look_target: Vector3, is_combo: bool = false) -> void:
    clear_order_bubble()
    _walk_to(pickup_pos, look_target, func() -> void:
        _set_visit_state(VisitState.COMPLETED_COMBO if is_combo else VisitState.RECEIVING_SERVICE)
        set_anim_state(AnimState.HAPPY)
        if is_combo:
            show_reaction("Combo! Salamat!", ICON_STAR, 2.4)
        else:
            show_reaction("Salamat!", ICON_HEART, 2.2)
        _state_timer = 1.6
    )

func trigger_gentle_reminder() -> void:
    if visit_state != VisitState.WAITING_SEATED:
        return
    _set_visit_state(VisitState.GENTLE_REMINDER)
    set_anim_state(AnimState.WAITING)
    show_reaction("Ready soon?", ICON_CLOCK, 2.6)

func leave_due_to_patience() -> void:
    clear_order_bubble()
    if visit_state == VisitState.LEAVING_HAPPILY or visit_state == VisitState.LEAVING_PATIENCE_EXPIRED:
        return
    _set_visit_state(VisitState.LEAVING_PATIENCE_EXPIRED)
    set_anim_state(AnimState.DISAPPOINTED)
    show_reaction("Next time!", ICON_CLOCK, 2.2)
    _walk_to(_exit_point, _exit_point + Vector3(-1.0, 0.0, 0.0), func() -> void:
        visit_completed.emit(self, false)
    )

func set_order_driven_mode(enabled: bool) -> void:
    order_driven_mode = enabled
    if enabled:
        _patience_elapsed = 0.0


func _begin_ordering() -> void:
    _set_visit_state(VisitState.ORDERING)
    set_anim_state(AnimState.IDLE)
    var svc_icon := ICON_COFFEE if (profile != null and profile.preferred_service == "coffee") else ICON_WASHER
    show_reaction("One moment...", svc_icon, 2.0)
    _state_timer = 1.8
    reached_queue_front.emit(self)

func _physics_process(delta: float) -> void:
    if _is_moving:
        _step_navigation(delta)
        return

    velocity = Vector3.ZERO

    match visit_state:
        VisitState.ORDERING:
            _state_timer -= delta
            if _state_timer <= 0.0:
                # VisitManager listens to state/timer or advances automatically;
                # keep waiting calmly until manager assigns a seat or waiting spot.
                pass
        VisitState.WAITING_SEATED, VisitState.GENTLE_REMINDER:
            # Once a real laundry/coffee order is accepted, OrderManager owns
            # the customer's service patience and resolution. The generic
            # pre-order visit timer must not make an active order disappear.
            if order_driven_mode:
                _patience_elapsed = 0.0
            else:
                var max_patience := profile.patience_seconds if profile != null else 30.0
                _patience_elapsed += delta
                if visit_state == VisitState.WAITING_SEATED and _patience_elapsed >= max_patience * 0.65:
                    trigger_gentle_reminder()
                elif _patience_elapsed >= max_patience:
                    leave_due_to_patience()
        VisitState.RECEIVING_SERVICE, VisitState.COMPLETED_COMBO:
            _state_timer -= delta
            if _state_timer <= 0.0:
                _begin_happy_exit()

func _begin_happy_exit() -> void:
    _set_visit_state(VisitState.LEAVING_HAPPILY)
    var carry_anim := AnimState.CARRY_CUP if (profile != null and profile.preferred_service == "coffee") else AnimState.CARRY_BASKET
    set_anim_state(carry_anim)
    _walk_to(_exit_point, _exit_point + Vector3(-1.0, 0.0, 0.0), func() -> void:
        visit_completed.emit(self, true)
    )

func _walk_to(target_pos: Vector3, look_target: Vector3, on_arrived: Callable) -> void:
    _move_target = Vector3(target_pos.x, 0.0, target_pos.z)
    _face_target = look_target
    _on_arrival_callback = on_arrived
    _is_moving = true
    _stuck_timer = 0.0
    _last_progress_pos = global_position
    nav_agent.target_position = _move_target
    if anim_state != AnimState.CARRY_BASKET and anim_state != AnimState.CARRY_CUP:
        set_anim_state(AnimState.WALK)

func _step_navigation(delta: float) -> void:
    var dist := Vector2(global_position.x - _move_target.x, global_position.z - _move_target.z).length()
    if nav_agent.is_navigation_finished() or dist <= 0.36:
        _finish_navigation()
        return

    var next_pos := nav_agent.get_next_path_position()
    var dir := next_pos - global_position
    dir.y = 0.0
    if dir.length_squared() > 0.0004:
        dir = dir.normalized()
        velocity = dir * walk_speed
        face_point(global_position + dir, delta * 10.0)
    else:
        velocity = Vector3.ZERO

    move_and_slide()
    global_position.y = 0.0

    # Stuck timeout + safe recovery via open central hub.
    if global_position.distance_to(_last_progress_pos) > 0.10:
        _last_progress_pos = global_position
        _stuck_timer = 0.0
    else:
        _stuck_timer += delta
        if _stuck_timer >= stuck_timeout:
            if not _recovery_used:
                _recovery_used = true
                _stuck_timer = 0.0
                global_position = global_position.lerp(SAFE_RECOVERY_HUB, 0.35)
                nav_agent.target_position = _move_target
            else:
                _finish_navigation()

func _finish_navigation() -> void:
    _is_moving = false
    velocity = Vector3.ZERO
    face_point(_face_target, 1.0)
    var cb := _on_arrival_callback
    _on_arrival_callback = Callable()
    if cb.is_valid():
        cb.call()

func _set_visit_state(new_state: VisitState) -> void:
    if visit_state == new_state:
        return
    visit_state = new_state
    state_changed.emit(self, new_state)

func get_state_name() -> String:
    return VisitState.keys()[visit_state]
