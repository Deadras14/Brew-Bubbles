class_name OrderBoard
extends VBoxContainer

## Displays active Laundry & Coffee order cards in the HUD.
## Updates via OrderManager signals (no gameplay state owned here).

signal order_selected(order: OrderData)

const ICON_WASHER := "res://assets/ui/icons/washer.png"
const ICON_COFFEE := "res://assets/ui/icons/coffee.png"

var selected_order_id: String = ""
var _order_manager: OrderManager = null
var _cards_by_id: Dictionary = {} # order_id -> Dictionary of UI refs

func bind_order_manager(manager: OrderManager) -> void:
    _order_manager = manager
    _order_manager.order_created.connect(_on_order_created)
    _order_manager.order_updated.connect(_on_order_updated)
    _order_manager.order_served.connect(_on_order_removed)
    _order_manager.order_cancelled.connect(_on_order_removed)
    rebuild_all()

func select_order(order_id: String) -> void:
    selected_order_id = order_id
    for oid in _cards_by_id:
        _refresh_card_style(oid)

func rebuild_all() -> void:
    for child in get_children():
        child.queue_free()
    _cards_by_id.clear()
    if _order_manager == null:
        return
    for order in _order_manager.active_orders:
        _add_card(order)
    visible = not _cards_by_id.is_empty()

func _on_order_created(order: OrderData) -> void:
    _add_card(order)
    visible = true
    if selected_order_id.is_empty():
        selected_order_id = order.order_id
        _refresh_card_style(order.order_id)
        order_selected.emit(order)

func _on_order_updated(order: OrderData) -> void:
    if not _cards_by_id.has(order.order_id):
        _add_card(order)
    _update_card(order)

func _on_order_removed(order: OrderData, _extra: Variant = null) -> void:
    if _cards_by_id.has(order.order_id):
        var entry: Dictionary = _cards_by_id[order.order_id]
        var panel: Control = entry["panel"]
        if is_instance_valid(panel):
            panel.queue_free()
        _cards_by_id.erase(order.order_id)
    if selected_order_id == order.order_id:
        selected_order_id = ""
        if _order_manager != null and not _order_manager.active_orders.is_empty():
            var next_order: OrderData = _order_manager.active_orders[0]
            selected_order_id = next_order.order_id
            _refresh_card_style(selected_order_id)
            order_selected.emit(next_order)
    visible = not _cards_by_id.is_empty()

func _add_card(order: OrderData) -> void:
    var btn := Button.new()
    btn.name = "OrderCard_" + order.order_id
    btn.custom_minimum_size = Vector2(246.0, 78.0)
    btn.focus_mode = Control.FOCUS_NONE
    UIMotion.bind_tactile_button(btn)
    btn.pressed.connect(func() -> void:
        selected_order_id = order.order_id
        for oid in _cards_by_id:
            _refresh_card_style(oid)
        order_selected.emit(order)
    )
    add_child(btn)
    UIMotion.animate_card_enter(btn)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    margin.add_theme_constant_override("margin_left", 10)
    margin.add_theme_constant_override("margin_right", 12)
    margin.add_theme_constant_override("margin_top", 8)
    margin.add_theme_constant_override("margin_bottom", 8)
    btn.add_child(margin)

    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 9)
    margin.add_child(row)

    var accent := ColorRect.new()
    accent.custom_minimum_size = Vector2(4.0, 0.0)
    accent.color = Color("#3f9a83") if order.service_type == OrderData.ServiceType.LAUNDRY else Color("#b6764c")
    accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(accent)

    var icon := TextureRect.new()
    icon.texture = load(ICON_WASHER if order.service_type == OrderData.ServiceType.LAUNDRY else ICON_COFFEE) as Texture2D
    icon.custom_minimum_size = Vector2(42.0, 42.0)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(icon)

    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_theme_constant_override("separation", 2)
    row.add_child(col)

    var title_lbl := Label.new()
    title_lbl.add_theme_font_size_override("font_size", 14)
    title_lbl.add_theme_color_override("font_color", Color("#4b3d33"))
    title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(title_lbl)

    var step_lbl := Label.new()
    step_lbl.add_theme_font_size_override("font_size", 13)
    step_lbl.add_theme_color_override("font_color", Color("#2e5f58"))
    step_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(step_lbl)

    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = 1.0
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0.0, 8.0)
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var bar_bg := StyleBoxFlat.new()
    bar_bg.bg_color = Color("#eae2d3")
    bar_bg.set_corner_radius_all(4)
    var bar_fill := StyleBoxFlat.new()
    bar_fill.bg_color = Color("#3f9a83")
    bar_fill.set_corner_radius_all(4)
    bar.add_theme_stylebox_override("background", bar_bg)
    bar.add_theme_stylebox_override("fill", bar_fill)
    col.add_child(bar)

    _cards_by_id[order.order_id] = {
        "panel": btn,
        "title": title_lbl,
        "step": step_lbl,
        "bar": bar,
        "order": order,
    }
    _update_card(order)
    _refresh_card_style(order.order_id)

func _update_card(order: OrderData) -> void:
    if not _cards_by_id.has(order.order_id):
        return
    var entry: Dictionary = _cards_by_id[order.order_id]
    var combo_tag := " ★" if order.is_part_of_combo else ""
    (entry["title"] as Label).text = "%s · %s%s" % [order.customer_name, order.display_title, combo_tag]
    var step_lbl := entry["step"] as Label
    step_lbl.text = order.get_step_label()
    if order.state == OrderData.OrderState.READY_FOR_HANDOVER:
        step_lbl.add_theme_color_override("font_color", Color("#2a7b5f"))
    elif order.patience_warning_emitted:
        step_lbl.add_theme_color_override("font_color", Color("#b85a4a"))
    else:
        step_lbl.add_theme_color_override("font_color", Color("#2e5f58"))
    (entry["bar"] as ProgressBar).value = order.get_progress_ratio()

func _refresh_card_style(order_id: String) -> void:
    if not _cards_by_id.has(order_id):
        return
    var btn: Button = _cards_by_id[order_id]["panel"]
    var is_sel := (order_id == selected_order_id)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(1.0, 0.978, 0.92, 0.97) if is_sel else Color(1.0, 0.992, 0.968, 0.93)
    style.border_color = Color("#3c967e") if is_sel else Color("#d8cab4")
    style.set_border_width_all(3 if is_sel else 2)
    style.set_corner_radius_all(16)
    style.shadow_color = Color(0.14, 0.22, 0.20, 0.18 if is_sel else 0.12)
    style.shadow_size = 10 if is_sel else 6
    style.shadow_offset = Vector2(0, 4 if is_sel else 2)
    var hover := style.duplicate() as StyleBoxFlat
    hover.bg_color = Color(1.0, 0.985, 0.94, 0.99)
    btn.add_theme_stylebox_override("normal", style)
    btn.add_theme_stylebox_override("hover", hover)
    btn.add_theme_stylebox_override("pressed", style)
