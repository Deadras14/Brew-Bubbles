class_name CashierCheckoutPanel
extends ColorRect

## Interactive Philippine Peso (₱) Cashier & Giving Change modal for Brew & Bubbles.
## Customers hand realistic Peso bills/coins; the player taps Peso bills & coins
## from the cash drawer to give exact change and complete the sale.

signal checkout_completed(order: OrderData, amount_paid: int, change_given: int)

const PESO_BILLS: Array[Dictionary] = [
    {"value": 20, "label": "₱20", "bg": Color("#e08b4f"), "border": Color("#a85d2a")},
    {"value": 50, "label": "₱50", "bg": Color("#d96b6b"), "border": Color("#9c4242")},
    {"value": 100, "label": "₱100", "bg": Color("#8b74b8"), "border": Color("#5d4987")},
    {"value": 200, "label": "₱200", "bg": Color("#6aa876"), "border": Color("#44784e")},
    {"value": 500, "label": "₱500", "bg": Color("#e3b549"), "border": Color("#a87f24")},
    {"value": 1000, "label": "₱1000", "bg": Color("#5d99c6"), "border": Color("#386b91")},
]

const PESO_COINS: Array[Dictionary] = [
    {"value": 1, "label": "₱1", "bg": Color("#cfd4d8"), "border": Color("#8d949b"), "text": Color("#3b3530")},
    {"value": 5, "label": "₱5", "bg": Color("#e8c872"), "border": Color("#ad8b36"), "text": Color("#453414")},
    {"value": 10, "label": "₱10", "bg": Color("#d6d9dc"), "border": Color("#b8953e"), "text": Color("#3a3228")},
    {"value": 20, "label": "₱20", "bg": Color("#ebc665"), "border": Color("#8d949b"), "text": Color("#3a3228")},
]

var current_order: OrderData = null
var total_due: int = 0
var customer_tender: int = 0
var change_due: int = 0
var change_given: int = 0
var _given_items: Array[int] = []

var _order_label: Label
var _total_label: Label
var _tender_label: Label
var _change_due_label: Label
var _change_given_label: Label
var _tray_label: Label
var _hint_label: Label
var _confirm_btn: Button
var _clear_btn: Button

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    color = Color(0.12, 0.18, 0.17, 0.52)
    visible = false
    _build_ui()

func open_for_order(order: OrderData) -> void:
    if order == null:
        return
    current_order = order
    total_due = maxi(1, int(order.quoted_reward))
    customer_tender = _pick_realistic_peso_tender(total_due)
    change_due = maxi(0, customer_tender - total_due)
    change_given = 0
    _given_items.clear()
    _refresh_display()
    visible = true
    UIMotion.animate_panel_open(self)

func close_checkout() -> void:
    visible = false
    current_order = null

func add_change_denomination(amount: int) -> void:
    if amount <= 0 or not visible:
        return
    change_given += amount
    _given_items.append(amount)
    var am := get_node_or_null("/root/AudioManager")
    if am != null:
        am.play_event("ui_click")
    _refresh_display()

func clear_change_tray() -> void:
    change_given = 0
    _given_items.clear()
    _refresh_display()

func confirm_checkout() -> bool:
    if current_order == null or change_given != change_due:
        return false
    var completed_order := current_order
    var paid := customer_tender
    var given := change_given
    visible = false
    current_order = null
    checkout_completed.emit(completed_order, paid, given)
    return true

func _pick_realistic_peso_tender(price: int) -> int:
    # Choose realistic Philippine Peso bill/coin combinations customers hand at a café/laundry cashier.
    var options: Array[int] = []
    for bill in [50, 100, 200, 500, 1000]:
        if bill >= price and bill <= price + 450:
            options.append(bill)
    # Also allow rounded-up 20/50 combinations (e.g., ₱65 -> ₱70 or ₱100).
    var next_ten := int(ceilf(float(price) / 10.0)) * 10
    if next_ten > price and not options.has(next_ten):
        options.append(next_ten)
    if options.is_empty():
        options.append(int(ceilf(float(price) / 100.0)) * 100)
    var idx: int = absi(price * 7 + (current_order.order_id.hash() if current_order != null else 0)) % options.size()
    return options[idx]

func _build_ui() -> void:
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var card := PanelContainer.new()
    card.name = "CashierCard"
    card.custom_minimum_size = Vector2(650.0, 510.0)
    var st := StyleBoxFlat.new()
    st.bg_color = Color("#fffaf0")
    st.border_color = Color("#c8ad83")
    st.set_border_width_all(3)
    st.set_corner_radius_all(24)
    st.shadow_color = Color(0.12, 0.20, 0.18, 0.24)
    st.shadow_size = 18
    st.shadow_offset = Vector2(0, 6)
    st.content_margin_left = 24
    st.content_margin_right = 24
    st.content_margin_top = 18
    st.content_margin_bottom = 18
    card.add_theme_stylebox_override("panel", st)
    center.add_child(card)

    var vbox := VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 10)
    card.add_child(vbox)

    # Header
    var hdr := HBoxContainer.new()
    vbox.add_child(hdr)

    var title := Label.new()
    title.text = "Cashier Register — Philippine Peso (₱)"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 20)
    title.add_theme_color_override("font_color", Color("#235850"))
    hdr.add_child(title)

    var close_btn := Button.new()
    close_btn.name = "CloseCashierButton"
    close_btn.text = "Later"
    close_btn.custom_minimum_size = Vector2(82.0, 38.0)
    UIMotion.bind_tactile_button(close_btn)
    close_btn.pressed.connect(close_checkout)
    hdr.add_child(close_btn)

    _order_label = Label.new()
    _order_label.add_theme_font_size_override("font_size", 15)
    _order_label.add_theme_color_override("font_color", Color("#4b3d33"))
    vbox.add_child(_order_label)

    # Receipt / Register LCD summary bar
    var lcd := PanelContainer.new()
    var lcd_st := StyleBoxFlat.new()
    lcd_st.bg_color = Color("#eef6f2")
    lcd_st.border_color = Color("#84b8a5")
    lcd_st.set_border_width_all(2)
    lcd_st.set_corner_radius_all(14)
    lcd_st.content_margin_left = 14
    lcd_st.content_margin_right = 14
    lcd_st.content_margin_top = 10
    lcd_st.content_margin_bottom = 10
    lcd.add_theme_stylebox_override("panel", lcd_st)
    vbox.add_child(lcd)

    var lcd_grid := HBoxContainer.new()
    lcd_grid.add_theme_constant_override("separation", 12)
    lcd.add_child(lcd_grid)

    _total_label = _make_stat_box(lcd_grid, "TOTAL DUE", "₱0", Color("#3f332a"))
    _tender_label = _make_stat_box(lcd_grid, "CUSTOMER PAYS", "₱0", Color("#2a6b8a"))
    _change_due_label = _make_stat_box(lcd_grid, "CHANGE DUE", "₱0", Color("#b85a4a"))
    _change_given_label = _make_stat_box(lcd_grid, "YOUR CHANGE", "₱0", Color("#247a5e"))

    # Bills Drawer
    var bills_hdr := Label.new()
    bills_hdr.text = "Peso Bills (Tap to give change):"
    bills_hdr.add_theme_font_size_override("font_size", 13)
    bills_hdr.add_theme_color_override("font_color", Color("#5c4f43"))
    vbox.add_child(bills_hdr)

    var bills_row := HBoxContainer.new()
    bills_row.alignment = BoxContainer.ALIGNMENT_CENTER
    bills_row.add_theme_constant_override("separation", 8)
    vbox.add_child(bills_row)
    for b in PESO_BILLS:
        var btn := Button.new()
        btn.name = "BillBtn_%d" % int(b["value"])
        btn.text = str(b["label"])
        btn.custom_minimum_size = Vector2(92.0, 50.0)
        btn.focus_mode = Control.FOCUS_NONE
        btn.add_theme_font_size_override("font_size", 16)
        btn.add_theme_color_override("font_color", Color.WHITE)
        _style_money_button(btn, b["bg"], b["border"], 10)
        UIMotion.bind_tactile_button(btn)
        var val := int(b["value"])
        btn.pressed.connect(func() -> void: add_change_denomination(val))
        bills_row.add_child(btn)

    # Coins Drawer
    var coins_hdr := Label.new()
    coins_hdr.text = "Peso Coins:"
    coins_hdr.add_theme_font_size_override("font_size", 13)
    coins_hdr.add_theme_color_override("font_color", Color("#5c4f43"))
    vbox.add_child(coins_hdr)

    var coins_row := HBoxContainer.new()
    coins_row.alignment = BoxContainer.ALIGNMENT_CENTER
    coins_row.add_theme_constant_override("separation", 14)
    vbox.add_child(coins_row)
    for c in PESO_COINS:
        var cbtn := Button.new()
        cbtn.name = "CoinBtn_%d" % int(c["value"])
        cbtn.text = str(c["label"])
        cbtn.custom_minimum_size = Vector2(64.0, 64.0)
        cbtn.focus_mode = Control.FOCUS_NONE
        cbtn.add_theme_font_size_override("font_size", 16)
        cbtn.add_theme_color_override("font_color", c["text"])
        _style_money_button(cbtn, c["bg"], c["border"], 32)
        UIMotion.bind_tactile_button(cbtn)
        var cval := int(c["value"])
        cbtn.pressed.connect(func() -> void: add_change_denomination(cval))
        coins_row.add_child(cbtn)

    # Change Tray readout + status hint
    _tray_label = Label.new()
    _tray_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _tray_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _tray_label.add_theme_font_size_override("font_size", 13)
    _tray_label.add_theme_color_override("font_color", Color("#4b3d33"))
    vbox.add_child(_tray_label)

    _hint_label = Label.new()
    _hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _hint_label.add_theme_font_size_override("font_size", 14)
    _hint_label.add_theme_color_override("font_color", Color("#235850"))
    vbox.add_child(_hint_label)

    # Action row
    var footer := HBoxContainer.new()
    footer.alignment = BoxContainer.ALIGNMENT_CENTER
    footer.add_theme_constant_override("separation", 14)
    vbox.add_child(footer)

    _clear_btn = Button.new()
    _clear_btn.name = "ClearChangeButton"
    _clear_btn.text = "Clear Tray"
    _clear_btn.custom_minimum_size = Vector2(138.0, 48.0)
    _clear_btn.focus_mode = Control.FOCUS_NONE
    _style_money_button(_clear_btn, Color("#d47364"), Color("#9e4d41"), 14)
    _clear_btn.add_theme_color_override("font_color", Color.WHITE)
    UIMotion.bind_tactile_button(_clear_btn)
    _clear_btn.pressed.connect(clear_change_tray)
    footer.add_child(_clear_btn)

    _confirm_btn = Button.new()
    _confirm_btn.name = "ConfirmCheckoutButton"
    _confirm_btn.text = "Give Change & Complete"
    _confirm_btn.custom_minimum_size = Vector2(260.0, 50.0)
    _confirm_btn.focus_mode = Control.FOCUS_NONE
    _style_money_button(_confirm_btn, Color("#2f9676"), Color("#1e6b53"), 16)
    _confirm_btn.add_theme_color_override("font_color", Color.WHITE)
    UIMotion.bind_tactile_button(_confirm_btn)
    _confirm_btn.pressed.connect(confirm_checkout)
    footer.add_child(_confirm_btn)

func _make_stat_box(parent: Control, heading: String, initial_val: String, val_color: Color) -> Label:
    var box := VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.alignment = BoxContainer.ALIGNMENT_CENTER
    parent.add_child(box)

    var h := Label.new()
    h.text = heading
    h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    h.add_theme_font_size_override("font_size", 11)
    h.add_theme_color_override("font_color", Color("#6a5c50"))
    box.add_child(h)

    var v := Label.new()
    v.text = initial_val
    v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_theme_font_size_override("font_size", 21)
    v.add_theme_color_override("font_color", val_color)
    box.add_child(v)
    return v

func _style_money_button(btn: Button, bg: Color, border: Color, radius: int) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = bg
    normal.border_color = border
    normal.border_width_left = 2
    normal.border_width_top = 2
    normal.border_width_right = 2
    normal.border_width_bottom = 3
    normal.set_corner_radius_all(radius)
    normal.shadow_color = Color(0.14, 0.20, 0.18, 0.15)
    normal.shadow_size = 5
    normal.shadow_offset = Vector2(0, 2)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = bg.lightened(0.09)
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = bg.darkened(0.10)
    var disabled := normal.duplicate() as StyleBoxFlat
    disabled.bg_color = Color("#d8d2c6")
    disabled.border_color = Color("#b8b0a2")
    btn.add_theme_stylebox_override("normal", normal)
    btn.add_theme_stylebox_override("hover", hover)
    btn.add_theme_stylebox_override("pressed", pressed)
    btn.add_theme_stylebox_override("disabled", disabled)

func _refresh_display() -> void:
    if current_order == null:
        return
    _order_label.text = "Customer: %s  ·  Order: %s" % [current_order.customer_name, current_order.display_title]
    _total_label.text = "₱%d" % total_due
    _tender_label.text = "₱%d" % customer_tender
    _change_due_label.text = "₱%d" % change_due
    _change_given_label.text = "₱%d" % change_given

    if _given_items.is_empty():
        _tray_label.text = "Change Tray: (Empty)"
    else:
        var parts: PackedStringArray = PackedStringArray()
        for v in _given_items:
            parts.append("₱%d" % v)
        _tray_label.text = "Change Tray: " + " + ".join(parts)

    var diff := change_due - change_given
    if diff == 0:
        _confirm_btn.disabled = false
        _confirm_btn.text = "Complete Sale (+₱%d)" % total_due if change_due == 0 else "Give ₱%d Change & Complete" % change_due
        _hint_label.text = "Exact change ready! Tap to complete payment."
        _hint_label.add_theme_color_override("font_color", Color("#247a5e"))
    elif diff > 0:
        _confirm_btn.disabled = true
        _confirm_btn.text = "Need ₱%d More Change" % diff
        _hint_label.text = "Tap Peso bills or coins to add ₱%d more." % diff
        _hint_label.add_theme_color_override("font_color", Color("#5c4f43"))
    else:
        _confirm_btn.disabled = true
        _confirm_btn.text = "Too Much Change (+₱%d)" % (-diff)
        _hint_label.text = "Oops! Too much by ₱%d — tap Clear Tray to recount." % (-diff)
        _hint_label.add_theme_color_override("font_color", Color("#b85a4a"))
