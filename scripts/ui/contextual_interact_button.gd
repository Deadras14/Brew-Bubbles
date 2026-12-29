class_name ContextualInteractButton
extends Control

## Large right-thumb contextual Action / Interact button for Sampay & Kape.
## Dynamically displays the nearest valid station action ("Use Washer", "Fold", "Brew", "Serve",
## or disabled "Move Closer"), tracks its own multitouch ID independently from VirtualJoystick,
## and debounces taps so one touch triggers one valid action only.

signal interact_pressed(station_id: String, action_id: String)

@export var debounce_msec: int = 160

var context_enabled: bool = false
var context_label: String = "Move Closer"
var context_station_id: String = ""
var context_action_id: String = ""
var input_enabled: bool = true

var _active_touch_id: int = -1
var _pressed_visual: bool = false
var _last_fire_msec: int = -1000
var _pill_label: Label

func _ready() -> void:
    custom_minimum_size = Vector2(108.0, 114.0)
    mouse_filter = Control.MOUSE_FILTER_STOP

    _pill_label = Label.new()
    _pill_label.text = context_label
    _pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _pill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _pill_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    _pill_label.offset_top = -30.0
    _pill_label.offset_bottom = 0.0
    _pill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _pill_label.add_theme_font_size_override("font_size", 13)
    _pill_label.add_theme_color_override("font_color", Color("#fffdf7"))
    add_child(_pill_label)
    queue_redraw()

func set_input_enabled(enabled: bool) -> void:
    input_enabled = enabled
    if not enabled:
        _active_touch_id = -1
        _pressed_visual = false
        queue_redraw()

func set_context(enabled: bool, label_text: String, station_id: String = "", action_id: String = "") -> void:
    var changed := (
        context_enabled != enabled
        or context_label != label_text
        or context_station_id != station_id
        or context_action_id != action_id
    )
    context_enabled = enabled
    context_label = label_text
    context_station_id = station_id
    context_action_id = action_id
    if _pill_label != null:
        _pill_label.text = label_text
    if changed:
        queue_redraw()

func trigger_interact() -> bool:
    if not input_enabled or not context_enabled:
        return false
    var now := Time.get_ticks_msec()
    if now - _last_fire_msec < debounce_msec:
        return false
    _last_fire_msec = now
    var am := get_node_or_null("/root/AudioManager")
    if am != null:
        am.play_event("ui_tap")
    HapticsManager.tap_light(get_tree())
    interact_pressed.emit(context_station_id, context_action_id)
    return true

func _gui_input(event: InputEvent) -> void:
    if not input_enabled:
        return
    if event is InputEventScreenTouch:
        var st := event as InputEventScreenTouch
        if st.pressed and _active_touch_id == -1:
            _active_touch_id = st.index
            _pressed_visual = true
            queue_redraw()
            trigger_interact()
            accept_event()
        elif not st.pressed and st.index == _active_touch_id:
            _active_touch_id = -1
            _pressed_visual = false
            queue_redraw()
            accept_event()
    elif event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_LEFT:
            if mb.pressed:
                _pressed_visual = true
                queue_redraw()
                trigger_interact()
                accept_event()
            elif _pressed_visual:
                _pressed_visual = false
                queue_redraw()
                accept_event()

func _draw() -> void:
    var circle_center := Vector2(size.x * 0.5, 42.0)
    var r := 38.0
    var active := input_enabled and context_enabled
    var scale_r := r * (0.93 if (_pressed_visual and active) else 1.0)

    # Circular cream button with warm shadow & mint/teal ring
    draw_circle(circle_center + Vector2(0.0, 3.0), scale_r, Color(0.18, 0.26, 0.24, 0.20))
    draw_circle(circle_center, scale_r, Color("#fff9ee") if active else Color(0.92, 0.90, 0.85, 0.72))
    draw_arc(circle_center, scale_r, 0.0, TAU, 44, Color("#4f9c88") if active else Color("#b6ada0"), 3.5, true)

    # Inner friendly tap / hand-action emblem
    var inner_col := Color("#2e7772") if active else Color("#8f897f")
    draw_circle(circle_center, 15.0, Color(0.47, 0.71, 0.62, 0.25) if active else Color(0.6, 0.6, 0.6, 0.15))
    draw_circle(circle_center, 8.0, inner_col)
    draw_arc(circle_center, 17.0, -PI * 0.75, -PI * 0.25, 16, inner_col, 2.5, true)

    # Bottom pill backing for contextual text label
    var pill_rect := Rect2(2.0, size.y - 30.0, size.x - 4.0, 28.0)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#2e7772") if active else Color("#8e887d")
    sb.border_color = Color("#fff9ee")
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(14)
    draw_style_box(sb, pill_rect)
