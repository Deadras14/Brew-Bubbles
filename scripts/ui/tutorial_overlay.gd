class_name TutorialOverlay
extends PanelContainer

## Event-driven, skippable interactive tutorial banner (Phase 5).
## Advances automatically on real OrderManager events, never creates fake orders,
## respects SettingsManager.tutorials_disabled, and can be replayed from Settings.

const TUTORIAL_STEPS: Dictionary = {
    "day1_laundry": [
        {"event": "manual", "text": "Welcome to Brew & Bubbles! Tap OPEN SHOP to welcome your first customer."},
        {"event": "order_created", "text": "Tap the Laundry Order card on the left to see what your customer needs."},
        {"event": "wash_started", "text": "Tap Load Washer to start washing the clothes."},
        {"event": "dry_started", "text": "Wash complete! Tap Move to Dryer to dry the clean laundry."},
        {"event": "order_served", "text": "Fold the dry clothes, then tap Serve / Return to finish!"},
    ],
    "day2_coffee": [
        {"event": "manual", "text": "Day 2 — Kape Counter unlocked! Customers can now order coffee."},
        {"event": "coffee_brew_started", "text": "Tap a Coffee Order card, then tap Brew Coffee at the counter."},
        {"event": "order_served", "text": "Add Milk if requested, then tap Serve / Return!"},
    ],
    "day3_combo": [
        {"event": "manual", "text": "Day 3 — Kape Habang Antay! Customers with ★ want both Laundry & Coffee."},
        {"event": "combo_completed", "text": "Serve their Coffee while Laundry washes for a +15 S-Coin Combo Bonus!"},
    ],
}

var _active_key: String = ""
var _step_idx: int = 0
var _text_label: Label
var _next_btn: Button
var _order_manager: OrderManager = null

func _ready() -> void:
    _build_ui()
    visible = false

func bind_order_manager(om: OrderManager) -> void:
    _order_manager = om
    _order_manager.order_created.connect(func(_o: OrderData) -> void: _on_gameplay_event("order_created"))
    _order_manager.order_updated.connect(func(o: OrderData) -> void:
        if o.service_type == OrderData.ServiceType.LAUNDRY and o.laundry_step == OrderData.LaundryStep.WASH and not o.step_timer_finished:
            _on_gameplay_event("wash_started")
        elif o.service_type == OrderData.ServiceType.LAUNDRY and o.laundry_step == OrderData.LaundryStep.DRY and not o.step_timer_finished:
            _on_gameplay_event("dry_started")
        elif o.service_type == OrderData.ServiceType.COFFEE and o.coffee_step == OrderData.CoffeeStep.BREW and not o.step_timer_finished:
            _on_gameplay_event("coffee_brew_started")
    )
    _order_manager.order_served.connect(func(_o: OrderData, _r: int) -> void: _on_gameplay_event("order_served"))
    _order_manager.combo_bonus_awarded.connect(func(_n: String, _b: int) -> void: _on_gameplay_event("combo_completed"))

func show_tutorial_if_needed(tutorial_key: String, force_replay: bool = false) -> void:
    if tutorial_key.is_empty() or not TUTORIAL_STEPS.has(tutorial_key):
        visible = false
        return
    var sm := get_node_or_null("/root/SettingsManager")
    if not force_replay and sm != null and bool(sm.tutorials_disabled):
        visible = false
        return
    var gs := get_node_or_null("/root/GameState")
    if not force_replay and gs != null and gs.is_tutorial_completed(tutorial_key):
        visible = false
        return
    _active_key = tutorial_key
    _step_idx = 0
    _update_text()
    UIMotion.animate_panel_open(self)

func _on_gameplay_event(event_name: String) -> void:
    if not visible or _active_key.is_empty():
        return
    var steps: Array = TUTORIAL_STEPS.get(_active_key, [])
    if _step_idx >= steps.size():
        return
    var expected: String = str(steps[_step_idx].get("event", "manual"))
    if expected == event_name:
        _on_next_pressed()

func _build_ui() -> void:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(1.0, 0.97, 0.89, 0.95)
    style.border_color = Color("#5a9b84")
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    style.content_margin_left = 10
    style.content_margin_right = 10
    style.content_margin_top = 5
    style.content_margin_bottom = 5
    add_theme_stylebox_override("panel", style)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    add_child(row)

    _text_label = Label.new()
    _text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _text_label.add_theme_font_size_override("font_size", 12)
    _text_label.add_theme_color_override("font_color", Color("#3a4d47"))
    row.add_child(_text_label)

    _next_btn = Button.new()
    _next_btn.text = "Next"
    _next_btn.custom_minimum_size = Vector2(58.0, 30.0)
    UIMotion.bind_tactile_button(_next_btn)
    _next_btn.pressed.connect(_on_next_pressed)
    row.add_child(_next_btn)

    var skip_btn := Button.new()
    skip_btn.text = "Skip"
    skip_btn.custom_minimum_size = Vector2(52.0, 30.0)
    UIMotion.bind_tactile_button(skip_btn)
    skip_btn.pressed.connect(_finish_tutorial)
    row.add_child(skip_btn)

func _update_text() -> void:
    var steps: Array = TUTORIAL_STEPS.get(_active_key, [])
    if _step_idx < steps.size():
        _text_label.text = str(steps[_step_idx]["text"])
        _next_btn.text = "Got it" if _step_idx == steps.size() - 1 else "Next"

func _on_next_pressed() -> void:
    var steps: Array = TUTORIAL_STEPS.get(_active_key, [])
    _step_idx += 1
    if _step_idx >= steps.size():
        _finish_tutorial()
    else:
        _update_text()

func _finish_tutorial() -> void:
    if not _active_key.is_empty():
        var gs := get_node_or_null("/root/GameState")
        var sm := get_node_or_null("/root/SaveManager")
        if gs != null:
            gs.mark_tutorial_completed(_active_key)
        if sm != null:
            sm.save_game()
    _active_key = ""
    visible = false
