class_name ShopUpgradesPanel
extends ColorRect

## Engaging Shop Equipment & Comfort Upgrades Panel (opened from the Equip HUD button).
## Players spend earned S-Coins on real gameplay upgrades (faster washers, dryers, espresso,
## comfier chairs for longer patience + bonus tips) which also complete the Upgrade Daily Goal!

signal upgrade_purchased(upgrade_id: String, title: String)

const UPGRADES: Array[Dictionary] = [
    {
        "id": "upgrade_staff_manager",
        "title": "Hire Tita Rose (Café & Counter Helper)",
        "desc": "Helps run the café & counter! Auto-accepts orders, preps coffee/cakes/pastries, and assists customers.",
        "cost": 220,
    },
    {
        "id": "upgrade_fast_wash",
        "title": "Turbo Spin Washers",
        "desc": "Wash cycles run 30% faster so Kuya Ben can handle more laundry loads!",
        "cost": 120,
    },
    {
        "id": "upgrade_fast_dry",
        "title": "Cozy Warm Dryers",
        "desc": "Dry cycles run 30% faster with fluffy, ready-to-fold results!",
        "cost": 140,
    },
    {
        "id": "upgrade_fast_brew",
        "title": "Barista Espresso Boiler",
        "desc": "Brew coffee & plate pastries 30% faster for smooth Café + Laundry combos!",
        "cost": 130,
    },
    {
        "id": "upgrade_comfy_seats",
        "title": "Comfy Café Cushions",
        "desc": "Customers wait +25% longer and leave +₱5 bonus tip per order!",
        "cost": 150,
    },
]

var _list_box: VBoxContainer
var _coins_lbl: Label

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    color = Color(0.14, 0.2, 0.19, 0.45)
    visible = false
    _build_ui()

func open_upgrades() -> void:
    visible = true
    _refresh()
    UIMotion.animate_panel_open(self)

func close_upgrades() -> void:
    visible = false

func _build_ui() -> void:
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(600.0, 480.0)
    var st := StyleBoxFlat.new()
    st.bg_color = Color("#fff9ee")
    st.border_color = Color("#c8ad83")
    st.set_border_width_all(3)
    st.set_corner_radius_all(20)
    st.content_margin_left = 22
    st.content_margin_right = 22
    st.content_margin_top = 18
    st.content_margin_bottom = 18
    card.add_theme_stylebox_override("panel", st)
    center.add_child(card)

    var vbox := VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 10)
    card.add_child(vbox)

    var hdr := HBoxContainer.new()
    vbox.add_child(hdr)

    var title := Label.new()
    title.text = "Shop & Staff Upgrades"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 21)
    title.add_theme_color_override("font_color", Color("#2e5f58"))
    hdr.add_child(title)

    var close_btn := Button.new()
    close_btn.text = "Close"
    close_btn.custom_minimum_size = Vector2(88.0, 40.0)
    UIMotion.bind_tactile_button(close_btn)
    close_btn.pressed.connect(close_upgrades)
    hdr.add_child(close_btn)

    _coins_lbl = Label.new()
    _coins_lbl.add_theme_font_size_override("font_size", 14)
    _coins_lbl.add_theme_color_override("font_color", Color("#5c4f43"))
    vbox.add_child(_coins_lbl)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    vbox.add_child(scroll)

    _list_box = VBoxContainer.new()
    _list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _list_box.add_theme_constant_override("separation", 8)
    scroll.add_child(_list_box)

func _refresh() -> void:
    if _list_box == null:
        return
    for c in _list_box.get_children():
        c.queue_free()

    var gs := get_node_or_null("/root/GameState")
    var coins: int = int(gs.coins) if gs != null else 0
    _coins_lbl.text = "Your Balance: ₱%d — Buy upgrades to speed up your shop & hire extra help!" % coins

    for up in UPGRADES:
        var uid := str(up["id"])
        var cost := int(up["cost"])
        var owned: bool = gs != null and bool(gs.has_upgrade(uid))

        var row_panel := PanelContainer.new()
        var rst := StyleBoxFlat.new()
        rst.bg_color = Color("#eaf4ee") if owned else Color("#f6efe1")
        rst.border_color = Color("#79b49d") if owned else Color("#d2bfa0")
        rst.set_border_width_all(2)
        rst.set_corner_radius_all(12)
        rst.content_margin_left = 12
        rst.content_margin_right = 12
        rst.content_margin_top = 8
        rst.content_margin_bottom = 8
        row_panel.add_theme_stylebox_override("panel", rst)
        _list_box.add_child(row_panel)

        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        row_panel.add_child(row)

        var left := VBoxContainer.new()
        left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(left)

        var lbl := Label.new()
        lbl.text = str(up["title"])
        lbl.add_theme_font_size_override("font_size", 15)
        lbl.add_theme_color_override("font_color", Color("#2e5f58"))
        left.add_child(lbl)

        var desc := Label.new()
        desc.text = str(up["desc"])
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        desc.add_theme_font_size_override("font_size", 12)
        desc.add_theme_color_override("font_color", Color("#5c4f43"))
        left.add_child(desc)

        var btn := Button.new()
        btn.custom_minimum_size = Vector2(126.0, 44.0)
        if owned:
            btn.text = "✓ Upgraded"
            btn.disabled = true
        else:
            btn.text = "Buy ₱%d" % cost
            btn.disabled = coins < cost
            UIMotion.bind_tactile_button(btn)
            var utitle := str(up["title"])
            btn.pressed.connect(func() -> void:
                if gs != null and gs.purchase_upgrade(uid, cost):
                    var am := get_node_or_null("/root/AudioManager")
                    if am != null:
                        am.play_event("combo_bonus")
                    var sm := get_node_or_null("/root/SaveManager")
                    if sm != null:
                        sm.save_game()
                    upgrade_purchased.emit(uid, utitle)
                    _refresh()
            )
        row.add_child(btn)
