class_name JournalAlbumScreen
extends ColorRect

## Phase 6 Neighborhood Journal / Album & Customer Profile Detail screen.
## Displays all 8 regulars in a responsive 4x2 grid, undiscovered locked states,
## friendship level/progress, favourites, story replay, and Next Neighborhood Unlock preview.

signal replay_story_requested(customer_id: String, story_dict: Dictionary)

var _community: CommunityManager = null
var _grid: GridContainer
var _detail_panel: VBoxContainer
var _grid_scroll: ScrollContainer
var _unlock_label: Label
var _title_label: Label

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    color = Color(0.14, 0.2, 0.19, 0.45)
    visible = false
    _build_ui()

func bind_community_manager(cm: CommunityManager) -> void:
    _community = cm

func open_album() -> void:
    visible = true
    _show_grid_view()
    UIMotion.animate_panel_open(self)

func open_customer_profile(customer_id: String) -> void:
    visible = true
    _show_detail_view(customer_id)

func close_album() -> void:
    visible = false

func _on_customer_card_pressed(customer_id: String) -> void:
    _show_detail_view(customer_id)


func _on_story_replay_button_pressed(customer_id: String, payload: Dictionary) -> void:
    replay_story_requested.emit(customer_id, payload)


func _build_ui() -> void:
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(780.0, 480.0)
    var st := StyleBoxFlat.new()
    st.bg_color = Color("#fff9ee")
    st.border_color = Color("#c8ad83")
    st.set_border_width_all(3)
    st.set_corner_radius_all(22)
    st.content_margin_left = 22
    st.content_margin_right = 22
    st.content_margin_top = 18
    st.content_margin_bottom = 18
    card.add_theme_stylebox_override("panel", st)
    center.add_child(card)

    var root_v := VBoxContainer.new()
    root_v.add_theme_constant_override("separation", 10)
    card.add_child(root_v)

    # Header bar
    var hdr := HBoxContainer.new()
    root_v.add_child(hdr)

    _title_label = Label.new()
    _title_label.text = "Neighborhood Journal (8 Regulars)"
    _title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _title_label.add_theme_font_size_override("font_size", 22)
    _title_label.add_theme_color_override("font_color", Color("#2e5f58"))
    hdr.add_child(_title_label)

    var close_btn := Button.new()
    close_btn.text = "Close"
    close_btn.custom_minimum_size = Vector2(92.0, 42.0)
    UIMotion.bind_tactile_button(close_btn)
    close_btn.pressed.connect(close_album)
    hdr.add_child(close_btn)

    # Next Neighborhood Unlock Preview bar
    var unlock_bg := PanelContainer.new()
    var ust := StyleBoxFlat.new()
    ust.bg_color = Color("#eaf4ee")
    ust.border_color = Color("#79b49d")
    ust.set_border_width_all(1)
    ust.set_corner_radius_all(10)
    ust.content_margin_left = 12
    ust.content_margin_right = 12
    ust.content_margin_top = 6
    ust.content_margin_bottom = 6
    unlock_bg.add_theme_stylebox_override("panel", ust)
    root_v.add_child(unlock_bg)

    _unlock_label = Label.new()
    _unlock_label.add_theme_font_size_override("font_size", 13)
    _unlock_label.add_theme_color_override("font_color", Color("#2e5f58"))
    unlock_bg.add_child(_unlock_label)

    # 8-Customer Grid View
    _grid_scroll = ScrollContainer.new()
    _grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root_v.add_child(_grid_scroll)

    _grid = GridContainer.new()
    _grid.columns = 4
    _grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _grid.add_theme_constant_override("h_separation", 10)
    _grid.add_theme_constant_override("v_separation", 10)
    _grid_scroll.add_child(_grid)

    # Customer Profile Detail View (toggled when a card is tapped)
    _detail_panel = VBoxContainer.new()
    _detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _detail_panel.add_theme_constant_override("separation", 8)
    _detail_panel.visible = false
    root_v.add_child(_detail_panel)

func _refresh_unlock_banner() -> void:
    if _community == null:
        _unlock_label.text = "Next Neighborhood Unlock: Open shop to meet your neighbors!"
        return
    var nxt := _community.get_next_unlock_preview()
    if nxt.is_empty():
        _unlock_label.text = "All Neighborhood Milestones Unlocked! Thank you for building a cozy community."
    else:
        _unlock_label.text = "Next Unlock: %s — %s (%d/%d)" % [
            str(nxt["title"]), str(nxt["description"]), int(nxt["progress"]), int(nxt["req_value"])
        ]

func _show_grid_view() -> void:
    _refresh_unlock_banner()
    _title_label.text = "Neighborhood Journal (%d/8 Met)" % (_community.discovered_ids.size() if _community != null else 0)
    _grid_scroll.visible = true
    _detail_panel.visible = false
    for c in _grid.get_children():
        c.queue_free()

    for reg in NeighborhoodCatalog.REGULARS:
        var cid := str(reg["id"])
        var discovered := _community != null and _community.discovered_ids.has(cid)
        var card_btn := Button.new()
        card_btn.custom_minimum_size = Vector2(170.0, 146.0)
        card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var cst := StyleBoxFlat.new()
        cst.bg_color = Color("#f6f0e2") if discovered else Color("#ece7dc")
        cst.border_color = Color("#79b49d") if discovered else Color("#c8c0b2")
        cst.set_border_width_all(2)
        cst.set_corner_radius_all(14)
        cst.content_margin_left = 10
        cst.content_margin_right = 10
        cst.content_margin_top = 8
        cst.content_margin_bottom = 8
        card_btn.add_theme_stylebox_override("normal", cst)
        card_btn.add_theme_stylebox_override("hover", cst)
        card_btn.add_theme_stylebox_override("pressed", cst)
        card_btn.add_theme_color_override("font_color", Color("#3b443e"))
        card_btn.add_theme_font_size_override("font_size", 13)

        if discovered:
            var pts := _community.get_rapport(cid)
            var lv := _community.get_friendship_level(cid)
            var done_stories := 0
            for s in reg["stories"]:
                if _community.completed_story_ids.has(str(s["id"])):
                    done_stories += 1
            card_btn.text = "%s\n%s\n♥ %s (%d pts)\nStories: %d/3" % [
                str(reg["name"]), str(reg["role"]), str(lv["name"]), pts, done_stories
            ]
            card_btn.pressed.connect(_on_customer_card_pressed.bind(cid))
        else:
            card_btn.text = "???\nUndiscovered Neighbor\nVisit the shop\nto meet!"
            card_btn.disabled = true
        _grid.add_child(card_btn)

func _show_detail_view(customer_id: String) -> void:
    _refresh_unlock_banner()
    var reg := NeighborhoodCatalog.get_regular(customer_id)
    if reg.is_empty():
        _show_grid_view()
        return
    _title_label.text = "%s — %s" % [str(reg["name"]), str(reg["role"])]
    _grid_scroll.visible = false
    _detail_panel.visible = true
    for c in _detail_panel.get_children():
        c.queue_free()

    var back_btn := Button.new()
    back_btn.text = "← Back to 8 Regulars"
    back_btn.custom_minimum_size = Vector2(180.0, 38.0)
    back_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    UIMotion.bind_tactile_button(back_btn)
    back_btn.pressed.connect(_show_grid_view)
    _detail_panel.add_child(back_btn)

    var pts := _community.get_rapport(customer_id) if _community != null else 0
    var lv := NeighborhoodCatalog.get_level_for_points(pts)
    var next_th := NeighborhoodCatalog.get_next_level_threshold(pts)
    var visits := int(_community.visit_counts.get(customer_id, 0)) if _community != null else 0

    var info := Label.new()
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_theme_font_size_override("font_size", 15)
    info.add_theme_color_override("font_color", Color("#4b3d33"))
    info.text = "%s (%s)\nVisits: %d   |   Friendship: %s (%d / %d pts)\nFavourite Coffee: %s   |   Favourite Laundry: %s" % [
        str(reg["bio"]), str(reg["trait"]), visits, str(lv["name"]), pts, next_th,
        str(reg["fav_coffee"]).replace("_", " ").capitalize(),
        str(reg["fav_laundry"]).replace("_", " ").capitalize(),
    ]
    _detail_panel.add_child(info)

    var bar := ProgressBar.new()
    bar.min_value = 0
    bar.max_value = maxi(1, next_th)
    bar.value = mini(pts, next_th)
    bar.custom_minimum_size = Vector2(0.0, 18.0)
    _detail_panel.add_child(bar)

    var st_hdr := Label.new()
    st_hdr.text = "Neighborhood Stories:"
    st_hdr.add_theme_font_size_override("font_size", 16)
    st_hdr.add_theme_color_override("font_color", Color("#2e5f58"))
    _detail_panel.add_child(st_hdr)

    for st in reg["stories"]:
        var sid := str(st["id"])
        var unlocked := _community != null and _community.unlocked_story_ids.has(sid)
        var completed := _community != null and _community.completed_story_ids.has(sid)
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        _detail_panel.add_child(row)

        var lbl := Label.new()
        lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        lbl.add_theme_font_size_override("font_size", 14)
        lbl.add_theme_color_override("font_color", Color("#3b443e") if unlocked else Color("#8a8378"))
        if completed:
            lbl.text = "✓ %s (Completed)" % str(st["title"])
        elif unlocked:
            lbl.text = "★ %s (Ready to Read)" % str(st["title"])
        else:
            lbl.text = "🔒 Locked — Reach Friendship Lv %d" % int(st["req_level"])
        row.add_child(lbl)

        if unlocked:
            var play_btn := Button.new()
            play_btn.text = "Replay" if completed else "Read"
            play_btn.custom_minimum_size = Vector2(96.0, 38.0)
            UIMotion.bind_tactile_button(play_btn)
            var payload := (st as Dictionary).duplicate(true)
            payload["customer_id"] = customer_id
            payload["customer_name"] = str(reg["name"])
            play_btn.pressed.connect(_on_story_replay_button_pressed.bind(customer_id, payload))
            row.add_child(play_btn)
