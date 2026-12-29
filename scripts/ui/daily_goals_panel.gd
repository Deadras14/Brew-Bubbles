class_name DailyGoalsPanel
extends ColorRect

## Phase 6 Daily Goals modal — displays 3 fair, achievable in-game day goals
## with live progress bars and idempotent S-Coin reward claiming.

var _community: CommunityManager = null
var _list_box: VBoxContainer
var _subtitle_label: Label

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    color = Color(0.14, 0.2, 0.19, 0.42)
    visible = false
    _build_ui()

func bind_community_manager(cm: CommunityManager) -> void:
    _community = cm
    if _community != null:
        _community.daily_goals_changed.connect(_refresh)

func open_goals() -> void:
    visible = true
    _refresh()
    UIMotion.animate_panel_open(self)

func close_goals() -> void:
    visible = false

func _on_claim_goal_button_pressed(goal_id: String) -> void:
    if _community != null:
        _community.claim_goal_reward(goal_id)


func _build_ui() -> void:
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(540.0, 360.0)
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
    vbox.add_theme_constant_override("separation", 12)
    card.add_child(vbox)

    var hdr := HBoxContainer.new()
    vbox.add_child(hdr)

    var title := Label.new()
    title.text = "Daily Neighborhood Goals"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 21)
    title.add_theme_color_override("font_color", Color("#2e5f58"))
    hdr.add_child(title)

    var close_btn := Button.new()
    close_btn.text = "Close"
    close_btn.custom_minimum_size = Vector2(88.0, 40.0)
    UIMotion.bind_tactile_button(close_btn)
    close_btn.pressed.connect(close_goals)
    hdr.add_child(close_btn)

    _subtitle_label = Label.new()
    _subtitle_label.text = "Optional cozy goals — no penalties for missed goals!"
    _subtitle_label.add_theme_font_size_override("font_size", 13)
    _subtitle_label.add_theme_color_override("font_color", Color("#6a5c4e"))
    vbox.add_child(_subtitle_label)

    _list_box = VBoxContainer.new()
    _list_box.add_theme_constant_override("separation", 10)
    vbox.add_child(_list_box)

func _refresh() -> void:
    if _list_box == null or _community == null:
        return
    for c in _list_box.get_children():
        c.queue_free()

    _subtitle_label.text = "Day %d Goals (%d/3 Complete) — Optional, no streak penalties." % [
        _community.goals_day, _community.get_goals_completed_count()
    ]

    for g in _community.active_goals:
        var row_panel := PanelContainer.new()
        var rst := StyleBoxFlat.new()
        rst.bg_color = Color("#f6efe1")
        rst.border_color = Color("#79b49d") if int(g["current"]) >= int(g["target"]) else Color("#d2bfa0")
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
        lbl.text = "%s (%d/%d)" % [str(g["title"]), int(g["current"]), int(g["target"])]
        lbl.add_theme_font_size_override("font_size", 15)
        lbl.add_theme_color_override("font_color", Color("#2e5f58"))
        left.add_child(lbl)

        var desc := Label.new()
        desc.text = str(g["desc"])
        desc.add_theme_font_size_override("font_size", 12)
        desc.add_theme_color_override("font_color", Color("#5c4f43"))
        left.add_child(desc)

        var bar := ProgressBar.new()
        bar.min_value = 0
        bar.max_value = maxi(1, int(g["target"]))
        bar.value = mini(int(g["current"]), int(g["target"]))
        bar.custom_minimum_size = Vector2(0.0, 12.0)
        left.add_child(bar)

        var btn := Button.new()
        btn.custom_minimum_size = Vector2(118.0, 46.0)
        var gid := str(g["id"])
        if bool(g["claimed"]):
            btn.text = "✓ Claimed"
            btn.disabled = true
        elif int(g["current"]) >= int(g["target"]):
            btn.text = "Claim +%d" % int(g["reward"])
            UIMotion.bind_tactile_button(btn)
            btn.pressed.connect(_on_claim_goal_button_pressed.bind(gid))
        else:
            btn.text = "+%d Coins" % int(g["reward"])
            btn.disabled = true
        row.add_child(btn)
