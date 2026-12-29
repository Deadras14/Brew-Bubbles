class_name ShopVirtualJoystick
extends Control

## Cozy mobile analog Virtual Joystick for Sampay & Kape.
## Supports independent multitouch (tracks its own touch index), desktop mouse drag,
## configurable dead zone & sensitivity, smooth knob return, and modal/pause disabling.

signal vector_changed(vec: Vector2)

@export_range(32.0, 72.0, 1.0) var max_radius: float = 46.0
@export_range(0.05, 0.35, 0.01) var dead_zone: float = 0.14
@export_range(0.5, 1.5, 0.05) var sensitivity: float = 1.0

var output_vector: Vector2 = Vector2.ZERO
var input_enabled: bool = true

var _active_touch_id: int = -1
var _mouse_active: bool = false
var _knob_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
    custom_minimum_size = Vector2(132.0, 132.0)
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()

func set_input_enabled(enabled: bool) -> void:
    input_enabled = enabled
    if not enabled:
        reset_joystick()

func reset_joystick() -> void:
    _active_touch_id = -1
    _mouse_active = false
    _knob_offset = Vector2.ZERO
    if output_vector != Vector2.ZERO:
        output_vector = Vector2.ZERO
        vector_changed.emit(Vector2.ZERO)
    queue_redraw()

func _process(delta: float) -> void:
    if _active_touch_id == -1 and not _mouse_active and _knob_offset.length_squared() > 0.25:
        _knob_offset = _knob_offset.move_toward(Vector2.ZERO, 420.0 * delta)
        queue_redraw()

func _input(event: InputEvent) -> void:
    # Track active drag & release globally once captured so sliding a thumb outside
    # the joystick circle NEVER sticks or drops the release event on Android/iOS!
    if _active_touch_id != -1:
        if event is InputEventScreenDrag:
            var sd := event as InputEventScreenDrag
            if sd.index == _active_touch_id:
                var local_p := get_global_transform_with_canvas().affine_inverse() * sd.position
                _update_from_local_pos(local_p)
                get_viewport().set_input_as_handled()
        elif event is InputEventScreenTouch:
            var st := event as InputEventScreenTouch
            if not st.pressed and st.index == _active_touch_id:
                reset_joystick()
                get_viewport().set_input_as_handled()
    elif _mouse_active:
        if event is InputEventMouseMotion:
            var mm := event as InputEventMouseMotion
            var local_p := get_global_transform_with_canvas().affine_inverse() * mm.position
            _update_from_local_pos(local_p)
            get_viewport().set_input_as_handled()
        elif event is InputEventMouseButton:
            var mb := event as InputEventMouseButton
            if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
                reset_joystick()
                get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
    if not input_enabled:
        return

    if event is InputEventScreenTouch:
        var st := event as InputEventScreenTouch
        if st.pressed and _active_touch_id == -1:
            _active_touch_id = st.index
            _update_from_local_pos(st.position)
            accept_event()
        elif not st.pressed and st.index == _active_touch_id:
            reset_joystick()
            accept_event()
    elif event is InputEventScreenDrag:
        var sd := event as InputEventScreenDrag
        if sd.index == _active_touch_id:
            _update_from_local_pos(sd.position)
            accept_event()
    elif event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_LEFT:
            if mb.pressed:
                _mouse_active = true
                _update_from_local_pos(mb.position)
                accept_event()
            elif _mouse_active:
                reset_joystick()
                accept_event()
    elif event is InputEventMouseMotion and _mouse_active:
        var mm := event as InputEventMouseMotion
        _update_from_local_pos(mm.position)
        accept_event()

func _update_from_local_pos(local_pos: Vector2) -> void:
    var center := size * 0.5
    var delta_v := local_pos - center
    var dist := delta_v.length()
    var clamped := delta_v.limit_length(max_radius)
    _knob_offset = clamped

    var norm_mag := clampf(dist / max_radius, 0.0, 1.0)
    var new_vec := Vector2.ZERO
    if norm_mag > dead_zone and dist > 0.001:
        var scaled := clampf(((norm_mag - dead_zone) / (1.0 - dead_zone)) * sensitivity, 0.0, 1.0)
        new_vec = (delta_v / dist) * scaled

    if not new_vec.is_equal_approx(output_vector):
        output_vector = new_vec
        vector_changed.emit(output_vector)
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    var outer_r := minf(size.x, size.y) * 0.47
    var is_pressed := (_active_touch_id != -1 or _mouse_active)

    # Soft shadow & warm cream translucent circular base
    draw_circle(center + Vector2(0.0, 3.0), outer_r, Color(0.22, 0.28, 0.25, 0.16))
    draw_circle(center, outer_r, Color(1.0, 0.976, 0.914, 0.78 if input_enabled else 0.42))
    draw_arc(center, outer_r, 0.0, TAU, 48, Color("#79b49d") if is_pressed else Color("#c8ad83"), 3.0, true)
    draw_arc(center, outer_r * 0.62, 0.0, TAU, 36, Color(0.47, 0.71, 0.62, 0.30), 1.5, true)

    # Subtle non-colour-only directional tick dots (N, S, E, W)
    var dot_col := Color(0.35, 0.52, 0.48, 0.55)
    for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
        draw_circle(center + dir * (outer_r * 0.78), 3.0, dot_col)

    # Mint / teal rounded thumb knob
    var knob_pos := center + _knob_offset
    var knob_r := outer_r * 0.40
    draw_circle(knob_pos + Vector2(0.0, 2.0), knob_r, Color(0.18, 0.30, 0.28, 0.22))
    draw_circle(knob_pos, knob_r, Color("#4f9c88") if is_pressed else Color("#6fb29d"))
    draw_arc(knob_pos, knob_r, 0.0, TAU, 32, Color("#fff9ee"), 2.5, true)
