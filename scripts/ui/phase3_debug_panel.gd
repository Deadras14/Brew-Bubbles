class_name Phase3DebugPanel
extends CanvasLayer

## Collapsible Phase 3 QA debug panel for testing customer spawning,
## multi-customer queueing, visit completion, patience exit, and helper movement.

var _visit_manager: CustomerVisitManager = null
var _helper: PlayerHelper = null
var _nav: ShopNavigation = null
var _drawer: PanelContainer = null
var _toggle_btn: Button = null
var _stats_label: Label = null

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey:
        var ke := event as InputEventKey
        if ke.pressed and not ke.echo and ke.keycode == KEY_F9:
            if _toggle_btn != null:
                _toggle_btn.visible = not _toggle_btn.visible
                if not _toggle_btn.visible and _drawer != null:
                    _drawer.visible = false

func setup(visit_manager: CustomerVisitManager, helper: PlayerHelper, nav: ShopNavigation) -> void:
    _visit_manager = visit_manager
    _helper = helper
    _nav = nav

func _ready() -> void:
    layer = 20
    _build_panel()

func _process(_delta: float) -> void:
    if _drawer == null or not _drawer.visible or _stats_label == null:
        return
    var active_n := _visit_manager.active_customers.size() if _visit_manager != null else 0
    var q_n := _visit_manager.get_queue_count() if _visit_manager != null else 0
    var s_n := _visit_manager.get_seated_count() if _visit_manager != null else 0
    var done_n := _visit_manager.completed_visits_count if _visit_manager != null else 0
    var poly_n := _nav.baked_polygon_count if _nav != null else 0
    var h_state: String = str(PlayerHelper.HelperState.keys()[_helper.helper_state]) if _helper != null else "-"
    _stats_label.text = "Nav polys: %d | Helper: %s\nCustomers: %d (Q:%d Wait:%d Done:%d)" % [
        poly_n, h_state, active_n, q_n, s_n, done_n
    ]

func _build_panel() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)

    _toggle_btn = Button.new()
    _toggle_btn.name = "DebugToggleButton"
    _toggle_btn.text = "Phase 3 QA"
    _toggle_btn.visible = false # Hidden in normal gameplay; press F9 to toggle QA drawer.
    _toggle_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
    _toggle_btn.offset_left = 20.0
    _toggle_btn.offset_top = 98.0
    _toggle_btn.offset_right = 132.0
    _toggle_btn.offset_bottom = 134.0
    _toggle_btn.pressed.connect(func() -> void:
        _drawer.visible = not _drawer.visible
    )
    root.add_child(_toggle_btn)

    _drawer = PanelContainer.new()
    _drawer.name = "DebugDrawer"
    _drawer.visible = false
    _drawer.set_anchors_preset(Control.PRESET_TOP_LEFT)
    _drawer.offset_left = 20.0
    _drawer.offset_top = 140.0
    _drawer.offset_right = 290.0
    _drawer.offset_bottom = 520.0
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.99, 0.96, 0.90, 0.94)
    style.border_color = Color("#7ca896")
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    _drawer.add_theme_stylebox_override("panel", style)
    root.add_child(_drawer)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 6)
    _drawer.add_child(col)

    _stats_label = Label.new()
    _stats_label.text = "Phase 3 QA"
    _stats_label.add_theme_font_size_override("font_size", 13)
    _stats_label.add_theme_color_override("font_color", Color("#355952"))
    col.add_child(_stats_label)

    _add_btn(col, "Spawn 1 Customer", func() -> void:
        if _visit_manager != null:
            _visit_manager.spawn_next_customer()
    )
    _add_btn(col, "Spawn 3 (Queue Test)", func() -> void:
        if _visit_manager != null:
            _visit_manager.spawn_queue_batch(3)
    )
    _add_btn(col, "Advance Waiting Visit", func() -> void:
        if _visit_manager != null:
            _visit_manager.advance_waiting_customers()
    )
    _add_btn(col, "Test Patience Exit", func() -> void:
        if _visit_manager != null:
            _visit_manager.trigger_patience_exit_on_one()
    )
    _add_btn(col, "Pause / Resume Spawning", func() -> void:
        if _visit_manager != null:
            _visit_manager.set_spawning_paused(not _visit_manager.spawning_paused)
    )
    _add_btn(col, "Reset Queue", func() -> void:
        if _visit_manager != null:
            _visit_manager.reset_queue()
    )
    _add_btn(col, "Demo Carry Prop (Helper)", func() -> void:
        if _helper != null:
            _helper.cycle_demo_carry_prop()
    )
    _add_btn(col, "Teleport Helper to Start", func() -> void:
        if _helper != null:
            _helper.global_position = Vector3(-4.20, 0.0, 1.50)
            _helper.set_anim_state(CharacterActor.AnimState.IDLE)
    )
    _add_btn(col, "Print Customer States", func() -> void:
        if _visit_manager != null:
            print("[Phase 3 QA]\n" + _visit_manager.get_customer_states_summary())
    )
    _add_btn(col, "Clear Customers", func() -> void:
        if _visit_manager != null:
            _visit_manager.clear_all_customers()
    )

func _add_btn(parent: VBoxContainer, label_text: String, cb: Callable) -> void:
    var b := Button.new()
    b.text = label_text
    b.custom_minimum_size = Vector2(0.0, 36.0)
    b.pressed.connect(cb)
    parent.add_child(b)
