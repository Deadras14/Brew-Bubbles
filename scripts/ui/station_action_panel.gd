class_name StationActionPanel
extends PanelContainer

## Context-sensitive one-tap action bar for the currently selected Laundry or Coffee order.
## Emits high-level action requests; never mutates coins or order state directly.

signal action_requested(action_id: String, order: OrderData, payload: String)

var current_order: OrderData = null
var _order_manager: OrderManager = null
var _header_label: Label
var _status_label: Label
var _buttons_row: HBoxContainer

func _ready() -> void:
    _build_layout()
    visible = false

func bind_order_manager(manager: OrderManager) -> void:
    _order_manager = manager
    _order_manager.order_updated.connect(_on_order_changed)
    _order_manager.order_served.connect(_on_order_ended)
    _order_manager.order_cancelled.connect(_on_order_ended)
    _order_manager.status_feedback.connect(_on_status_feedback)

func set_selected_order(order: OrderData) -> void:
    current_order = order
    _refresh()

func _on_order_changed(order: OrderData) -> void:
    if current_order != null and order.order_id == current_order.order_id:
        _refresh()

func _on_order_ended(order: OrderData, _extra: Variant = null) -> void:
    if current_order != null and order.order_id == current_order.order_id:
        current_order = null
        visible = false

func _on_status_feedback(msg: String, is_warning: bool) -> void:
    if _status_label == null:
        return
    _status_label.text = msg
    _status_label.add_theme_color_override("font_color", Color("#b85a4a") if is_warning else Color("#2e6b5c"))

func _build_layout() -> void:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(1.0, 0.988, 0.957, 0.96)
    style.border_color = Color(0.84, 0.78, 0.68, 0.92)
    style.set_border_width_all(2)
    style.set_corner_radius_all(22)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    style.shadow_color = Color(0.14, 0.22, 0.20, 0.18)
    style.shadow_size = 14
    style.shadow_offset = Vector2(0, 5)
    add_theme_stylebox_override("panel", style)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 6)
    add_child(col)

    _header_label = Label.new()
    _header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _header_label.add_theme_font_size_override("font_size", 15)
    _header_label.add_theme_color_override("font_color", Color("#4b3d33"))
    col.add_child(_header_label)

    _status_label = Label.new()
    _status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _status_label.add_theme_font_size_override("font_size", 13)
    _status_label.add_theme_color_override("font_color", Color("#2e6b5c"))
    col.add_child(_status_label)

    _buttons_row = HBoxContainer.new()
    _buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _buttons_row.add_theme_constant_override("separation", 10)
    col.add_child(_buttons_row)

func _refresh() -> void:
    for child in _buttons_row.get_children():
        child.queue_free()

    if current_order == null or current_order.is_terminal():
        visible = false
        return

    visible = true
    _header_label.text = "%s — %s (%s)" % [
        current_order.customer_name, current_order.display_title, current_order.get_step_label()
    ]

    if current_order.state == OrderData.OrderState.NEW:
        _add_action_button("Accept Order", "accept", "", Color("#4c967d"))
        return

    if current_order.state == OrderData.OrderState.READY_FOR_HANDOVER:
        _add_action_button("Cashier Checkout (₱%d)" % current_order.quoted_reward, "serve", "", Color("#2f9676"))
        return

    if current_order.service_type == OrderData.ServiceType.LAUNDRY:
        match current_order.laundry_step:
            OrderData.LaundryStep.RECEIVE:
                var ws := _order_manager.get_station_summary("washer") if _order_manager != null else {"free": 4, "total": 4}
                _add_action_button("Load Washer (%d/%d free)" % [ws["free"], ws["total"]], "wash", "", Color("#4a8f82"))
            OrderData.LaundryStep.WASH:
                if current_order.step_timer_finished:
                    var ds := _order_manager.get_station_summary("dryer") if _order_manager != null else {"free": 2, "total": 2}
                    _add_action_button("Move to Dryer (%d/%d free)" % [ds["free"], ds["total"]], "dry", "", Color("#c47566"))
                else:
                    _add_info_pill("Washing in progress...")
            OrderData.LaundryStep.DRY:
                if current_order.step_timer_finished:
                    _add_action_button("Fold Laundry", "fold", "", Color("#4a8f82"))
                else:
                    _add_info_pill("Drying in progress...")
            OrderData.LaundryStep.FOLD:
                _add_info_pill("Folding in progress...")
    else:
        match current_order.coffee_step:
            OrderData.CoffeeStep.RECEIVE:
                var es := _order_manager.get_station_summary("espresso") if _order_manager != null else {"free": 1, "total": 1}
                var menu_def: Dictionary = GameBalance.COFFEE_MENU.get(current_order.catalog_id, {})
                var cat := str(menu_def.get("category", "coffee"))
                var btn_label := "Brew Coffee" if cat == "coffee" else ("Plate Cake" if cat == "cake" else "Serve Pastry")
                var btn_col := Color("#8c6244") if cat == "coffee" else Color("#c27060")
                _add_action_button("%s (%d/%d free)" % [btn_label, es["free"], es["total"]], "brew", "", btn_col)
            OrderData.CoffeeStep.BREW:
                var menu_def_b: Dictionary = GameBalance.COFFEE_MENU.get(current_order.catalog_id, {})
                var cat_b := str(menu_def_b.get("category", "coffee"))
                _add_info_pill("Brewing coffee..." if cat_b == "coffee" else "Plating fresh pastry...")
            OrderData.CoffeeStep.ADD_TOPPING:
                # Present only the topping requested by this recipe. This prevents
                # an apparently valid but incorrect station action from confusing
                # a new player.
                if current_order.required_topping == "milk":
                    _add_action_button("Add Milk", "topping", "milk", Color("#568f84"))
                elif current_order.required_topping == "ice":
                    _add_action_button("Add Ice", "topping", "ice", Color("#5c87a8"))
                else:
                    _add_info_pill("Drink ready — return to customer")

func _add_action_button(label_text: String, action_id: String, payload: String, bg_color: Color) -> void:
    var b := Button.new()
    b.text = label_text
    b.custom_minimum_size = Vector2(166.0, 52.0)
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 15)
    b.add_theme_color_override("font_color", Color.WHITE)
    var style := StyleBoxFlat.new()
    style.bg_color = bg_color
    style.border_color = bg_color.darkened(0.22)
    style.border_width_left = 1
    style.border_width_top = 1
    style.border_width_right = 1
    style.border_width_bottom = 3
    style.set_corner_radius_all(16)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.shadow_color = Color(0.12, 0.20, 0.18, 0.16)
    style.shadow_size = 6
    style.shadow_offset = Vector2(0, 3)
    b.add_theme_stylebox_override("normal", style)
    var hover := style.duplicate() as StyleBoxFlat
    hover.bg_color = bg_color.lightened(0.08)
    b.add_theme_stylebox_override("hover", hover)
    var pressed := style.duplicate() as StyleBoxFlat
    pressed.bg_color = bg_color.darkened(0.12)
    pressed.border_width_top = 2
    pressed.border_width_bottom = 1
    b.add_theme_stylebox_override("pressed", pressed)
    UIMotion.bind_tactile_button(b, true)
    b.pressed.connect(func() -> void:
        action_requested.emit(action_id, current_order, payload)
    )
    _buttons_row.add_child(b)

func _add_info_pill(text_value: String) -> void:
    var lbl := Label.new()
    lbl.text = text_value
    lbl.add_theme_font_size_override("font_size", 15)
    lbl.add_theme_color_override("font_color", Color("#5e5147"))
    _buttons_row.add_child(lbl)
