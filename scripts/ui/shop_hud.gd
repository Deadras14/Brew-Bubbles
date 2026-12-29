class_name ShopHUD
extends CanvasLayer

## Reusable mobile-first HUD for Sampay & Kape.
## Uses provided PNG icons and NinePatchRect panels with responsive anchors for 16:9, 20:9, and 4:3.

signal open_shop_toggled(is_open: bool)
signal goals_pressed()
signal side_menu_pressed(section_id: String)
signal action_shortcut_pressed(action_id: String)
signal management_action_requested(action_id: String)

const ICON_DIR := "res://assets/ui/icons/"
const PANEL_DIR := "res://assets/ui/panels/"
const COZY_THEME: Theme = preload("res://assets/ui/cozy_shop_theme.tres")

const COLOR_TEXT_DARK := Color("#3f332a")
const COLOR_TEXT_TEAL := Color("#235850")
const COLOR_TEXT_MUTED := Color("#6f6257")
const COLOR_TEXT_LIGHT := Color("#fffef9")

const COLOR_SURFACE_CREAM := Color(1.0, 0.988, 0.957, 0.94)
const COLOR_SURFACE_BORDER := Color(0.86, 0.80, 0.70, 0.88)
const COLOR_SHADOW_SOFT := Color(0.14, 0.22, 0.20, 0.16)
const COLOR_EMERALD := Color("#2f9676")
const COLOR_CORAL := Color("#d46a5c")
const COLOR_TEAL_PILL := Color("#2b6b62")
const COLOR_MINT_PILL := Color("#d9efe6")

const TEX_PANEL_CREAM := PANEL_DIR + "panel_cream.png"
const TEX_PANEL_SHOP_NAME := PANEL_DIR + "panel_shop_name.png"
const TEX_PANEL_BOTTOM_BAR := PANEL_DIR + "panel_bottom_action_bar.png"
const TEX_PANEL_CARD := PANEL_DIR + "panel_order_card.png"
const TEX_BTN_GREEN := PANEL_DIR + "button_green.png"
const TEX_BTN_PLUM := PANEL_DIR + "button_plum.png"
const TEX_BTN_TEAL := PANEL_DIR + "button_teal.png"
const TEX_BTN_MINT := PANEL_DIR + "button_mint.png"

const SIDE_MENU_ITEMS: Array[Dictionary] = [
    {"id": "supplies", "label": "Supplies", "icon": "supplies.png", "tooltip": "View and restock detergent, coffee beans, milk and ice"},
    {"id": "staff", "label": "Staff", "icon": "staff.png", "tooltip": "View people currently on duty"},
    {"id": "journal", "label": "Journal", "icon": "journal.png", "tooltip": "Open customer profiles and neighborhood stories"},
    {"id": "boost", "label": "Boost", "icon": "boost.png", "tooltip": "View current shop boost status"},
    {"id": "equipment", "label": "Equip", "icon": "equipment.png", "tooltip": "View washer, dryer and station availability"},
]

const BOTTOM_SHORTCUTS: Array[Dictionary] = [
    {"id": "basket", "label": "Drop-off", "icon": "laundry_basket.png", "tooltip": "Move to laundry drop-off"},
    {"id": "washer", "label": "Washers", "icon": "washer.png", "tooltip": "Move to the washing machines"},
    {"id": "iron", "label": "Iron", "icon": "iron.png", "tooltip": "Move to the ironing station"},
    {"id": "towels", "label": "Fold", "icon": "folded_towel.png", "tooltip": "Move to the folding station"},
    {"id": "parcel", "label": "Cashier", "icon": "parcel.png", "tooltip": "Move to the cashier & payment counter"},
]

var shop_is_open: bool = false
var open_shop_button: Button
var open_shop_label: Label
var status_banner: PanelContainer
var status_banner_label: Label
var day_label: Label
var time_label: Label
var shop_name_label: Label
var level_label: Label
var coins_label: Label
var goals_progress_label: Label
var coming_soon_overlay: ColorRect
var coming_soon_title: Label
var coming_soon_body: Label
var feature_action_container: VBoxContainer
var order_board: OrderBoard
var station_action_panel: StationActionPanel
var tutorial_overlay: TutorialOverlay
var day_results_screen: DayResultsScreen
var settings_panel: SettingsPanel
var journal_album_screen: JournalAlbumScreen
var daily_goals_panel: DailyGoalsPanel
var story_dialogue_panel: StoryDialoguePanel
var shop_upgrades_panel: ShopUpgradesPanel
var cashier_checkout_panel: CashierCheckoutPanel
var virtual_joystick: ShopVirtualJoystick
var interact_button: ContextualInteractButton
var safe_root_control: Control
var _toast_timer: float = 0.0

func _ready() -> void:
    _build_ui()
    _bind_settings_and_shop_name()

func _process(delta: float) -> void:
    if _toast_timer > 0.0:
        _toast_timer -= delta
        if _toast_timer <= 0.0 and status_banner != null:
            status_banner.visible = false

func _bind_settings_and_shop_name() -> void:
    var gs := get_node_or_null("/root/GameState")
    if gs != null:
        if "shop_name" in gs:
            set_shop_name(str(gs.shop_name))
        if gs.has_signal("shop_name_changed"):
            gs.shop_name_changed.connect(set_shop_name)
    var sm := get_node_or_null("/root/SettingsManager")
    if sm != null:
        _apply_ui_scale()
        if sm.has_signal("settings_changed"):
            sm.settings_changed.connect(_apply_ui_scale)

func set_shop_name(new_name: String) -> void:
    if shop_name_label != null and not new_name.strip_edges().is_empty():
        shop_name_label.text = new_name.to_upper()

func _apply_ui_scale() -> void:
    var sm := get_node_or_null("/root/SettingsManager")
    if sm == null or not ("ui_scale" in sm):
        return
    var s := clampf(float(sm.ui_scale), 0.85, 1.25)
    if safe_root_control != null:
        safe_root_control.pivot_offset = safe_root_control.size * 0.5
        safe_root_control.scale = Vector2(s, s)
    _apply_mobile_control_layout()

func close_top_modal() -> bool:
    if cashier_checkout_panel != null and cashier_checkout_panel.visible:
        cashier_checkout_panel.close_checkout()
        return true
    if story_dialogue_panel != null and story_dialogue_panel.visible:
        story_dialogue_panel.visible = false
        return true
    if coming_soon_overlay != null and coming_soon_overlay.visible:
        hide_coming_soon()
        return true
    if settings_panel != null and settings_panel.visible:
        settings_panel.close_panel()
        return true
    if shop_upgrades_panel != null and shop_upgrades_panel.visible:
        shop_upgrades_panel.close_upgrades()
        return true
    if daily_goals_panel != null and daily_goals_panel.visible:
        daily_goals_panel.close_goals()
        return true
    if journal_album_screen != null and journal_album_screen.visible:
        journal_album_screen.close_album()
        return true
    if day_results_screen != null and day_results_screen.visible:
        day_results_screen.visible = false
        return true
    return false

func is_modal_open() -> bool:
    var cs := coming_soon_overlay != null and coming_soon_overlay.visible
    var dr := day_results_screen != null and day_results_screen.visible
    var sp := settings_panel != null and settings_panel.visible
    var ja := journal_album_screen != null and journal_album_screen.visible
    var dg := daily_goals_panel != null and daily_goals_panel.visible
    var sd := story_dialogue_panel != null and story_dialogue_panel.visible
    var up := shop_upgrades_panel != null and shop_upgrades_panel.visible
    var ch := cashier_checkout_panel != null and cashier_checkout_panel.visible
    return cs or dr or sp or ja or dg or sd or up or ch

func set_status_message(msg: String) -> void:
    if status_banner_label != null:
        status_banner_label.text = msg
    if status_banner != null:
        status_banner.visible = not msg.strip_edges().is_empty()
        _toast_timer = 3.5 if shop_is_open else 0.0

func set_shop_open_visual(is_open: bool) -> void:
    shop_is_open = is_open
    if open_shop_button == null:
        return
    if shop_is_open:
        _apply_pill_button_style(open_shop_button, COLOR_CORAL, 18)
        open_shop_label.text = "CLOSE SHOP"
        status_banner_label.text = "Shop Open — Tap orders on the left!"
    else:
        _apply_pill_button_style(open_shop_button, COLOR_EMERALD, 18)
        open_shop_label.text = "OPEN SHOP"
        status_banner_label.text = "Shop Closed — Tap OPEN SHOP to start the day"

func set_day_and_time(day_number: int, time_text: String) -> void:
    if day_label != null:
        day_label.text = "DAY %d" % day_number
    if time_label != null:
        time_label.text = time_text

func set_currency_and_level(_unused_level_number: int, coins_amount: int) -> void:
    # There is no implemented shop-level progression yet. Keep the star slot
    # as a neutral placeholder instead of incorrectly displaying the day as
    # a player/shop level.
    if level_label != null:
        level_label.text = "—"
    if coins_label != null:
        coins_label.text = "₱%d" % coins_amount

func set_goals_progress(completed: int, total: int) -> void:
    if goals_progress_label != null:
        goals_progress_label.text = "Goals %d/%d" % [completed, total]

func show_coming_soon(feature_name: String, phase_hint: String) -> void:
    # Backward-compatible alias for older call sites.
    show_feature_panel(feature_name, "This section is not enabled in the current build (%s)." % phase_hint)


func show_feature_panel(feature_name: String, body_text: String, actions: Array[Dictionary] = []) -> void:
    if coming_soon_overlay == null:
        return
    coming_soon_title.text = feature_name
    coming_soon_body.text = body_text
    if feature_action_container != null:
        for child in feature_action_container.get_children():
            feature_action_container.remove_child(child)
            child.free()
        for action_data in actions:
            var action_id := str(action_data.get("id", ""))
            var label_text := str(action_data.get("label", ""))
            if action_id.is_empty() or label_text.is_empty():
                continue
            var action_button := Button.new()
            action_button.name = "ManagementAction_" + action_id
            action_button.text = label_text
            action_button.custom_minimum_size = Vector2(220.0, 44.0)
            action_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
            _style_management_button(action_button)
            action_button.pressed.connect(_on_management_action_button_pressed.bind(action_id))
            feature_action_container.add_child(action_button)
    coming_soon_overlay.visible = true


func _style_management_button(btn: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#78b39d")
    normal.border_color = Color("#3e7c6d")
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(14)
    normal.content_margin_left = 12
    normal.content_margin_right = 12
    normal.content_margin_top = 6
    normal.content_margin_bottom = 6
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#8bc3ad")
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("#548e7a")
    btn.add_theme_stylebox_override("normal", normal)
    btn.add_theme_stylebox_override("hover", hover)
    btn.add_theme_stylebox_override("pressed", pressed)
    btn.add_theme_color_override("font_color", Color("#fffdf7"))
    btn.add_theme_color_override("font_hover_color", Color("#fffdf7"))
    btn.add_theme_color_override("font_pressed_color", Color("#fffdf7"))
    btn.add_theme_font_size_override("font_size", 15)


func hide_coming_soon() -> void:
    if coming_soon_overlay != null:
        coming_soon_overlay.visible = false

func _build_ui() -> void:
    var root_margin := MarginContainer.new()
    root_margin.name = "SafeAreaMargin"
    root_margin.theme = COZY_THEME
    root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root_margin.add_theme_constant_override("margin_left", 20)
    root_margin.add_theme_constant_override("margin_right", 20)
    root_margin.add_theme_constant_override("margin_top", 14)
    root_margin.add_theme_constant_override("margin_bottom", 14)
    add_child(root_margin)

    var safe_root := Control.new()
    safe_root.name = "HUDRoot"
    safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root_margin.add_child(safe_root)
    safe_root_control = safe_root

    _build_top_bar(safe_root)
    _build_status_banner(safe_root)
    _build_reserved_order_area(safe_root)
    _build_left_goals_button(safe_root)
    _build_right_side_menu(safe_root)
    _build_bottom_action_bar(safe_root)
    _build_mobile_controls(safe_root)
    _build_phase4_overlays(safe_root)
    _build_coming_soon_modal(safe_root)

func _build_top_bar(parent: Control) -> void:
    var top_bar := HBoxContainer.new()
    top_bar.name = "TopBar"
    top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
    top_bar.offset_bottom = 78.0
    top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_bar.add_theme_constant_override("separation", 12)
    parent.add_child(top_bar)

    # Top-left: Day, Time, Open/Close Shop button
    var left_panel := _make_modern_card(Vector2(356.0, 72.0), 24, COLOR_SURFACE_CREAM, COLOR_SURFACE_BORDER)
    left_panel.name = "TopLeftPanel"
    top_bar.add_child(left_panel)

    var left_margin := _make_margin(left_panel, 18, 12, 8, 8)
    var left_row := HBoxContainer.new()
    left_row.add_theme_constant_override("separation", 14)
    left_row.alignment = BoxContainer.ALIGNMENT_CENTER
    left_margin.add_child(left_row)

    var clock_col := VBoxContainer.new()
    clock_col.alignment = BoxContainer.ALIGNMENT_CENTER
    clock_col.add_theme_constant_override("separation", 2)
    left_row.add_child(clock_col)

    day_label = _make_label("DAY 1", 16, COLOR_TEXT_DARK)
    clock_col.add_child(day_label)

    var time_row := HBoxContainer.new()
    time_row.add_theme_constant_override("separation", 6)
    clock_col.add_child(time_row)

    var clock_icon := _make_icon_rect("clock.png", Vector2(20.0, 20.0))
    time_row.add_child(clock_icon)
    time_label = _make_label("8:00 AM", 15, COLOR_TEXT_TEAL)
    time_row.add_child(time_label)

    open_shop_button = Button.new()
    open_shop_button.name = "OpenShopButton"
    open_shop_button.custom_minimum_size = Vector2(168.0, 50.0)
    open_shop_button.focus_mode = Control.FOCUS_NONE
    open_shop_button.tooltip_text = "Open or close Brew & Bubbles."
    _apply_pill_button_style(open_shop_button, COLOR_EMERALD, 18)
    open_shop_button.pressed.connect(_on_open_shop_pressed)
    _bind_button_states(open_shop_button)
    left_row.add_child(open_shop_button)

    open_shop_label = _make_label("OPEN SHOP", 15, COLOR_TEXT_LIGHT)
    open_shop_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    open_shop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    open_shop_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    open_shop_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    open_shop_button.add_child(open_shop_label)

    # Flexible spacer
    var spacer_left := Control.new()
    spacer_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    spacer_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_bar.add_child(spacer_left)

    # Top-center: Shop name plaque hidden on HUD so the 3D back-wall "SAMPAY & KAPE" sign is never doubled.
    var plaque := _make_modern_card(Vector2(268.0, 60.0), 22, COLOR_SURFACE_CREAM, COLOR_SURFACE_BORDER)
    plaque.name = "ShopNamePlaque"
    plaque.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    plaque.visible = false
    top_bar.add_child(plaque)

    shop_name_label = _make_label("BREW & BUBBLES", 20, COLOR_TEXT_TEAL)
    shop_name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shop_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    shop_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    plaque.add_child(shop_name_label)

    # Flexible spacer
    var spacer_right := Control.new()
    spacer_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    spacer_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_bar.add_child(spacer_right)

    # Top-right: Clean real S-Coins capsule (no fake star/level placeholder dash)
    var right_panel := _make_modern_card(Vector2(174.0, 66.0), 24, COLOR_SURFACE_CREAM, COLOR_SURFACE_BORDER)
    right_panel.name = "TopRightPanel"
    top_bar.add_child(right_panel)

    var right_margin := _make_margin(right_panel, 18, 18, 8, 8)
    var right_row := HBoxContainer.new()
    right_row.alignment = BoxContainer.ALIGNMENT_CENTER
    right_row.add_theme_constant_override("separation", 10)
    right_margin.add_child(right_row)

    level_label = _make_label("", 16, COLOR_TEXT_DARK)
    level_label.visible = false
    right_row.add_child(level_label)

    var coin_row := HBoxContainer.new()
    coin_row.add_theme_constant_override("separation", 8)
    coin_row.alignment = BoxContainer.ALIGNMENT_CENTER
    right_row.add_child(coin_row)
    coin_row.add_child(_make_icon_rect("coin.png", Vector2(34.0, 34.0)))
    coins_label = _make_label("250", 21, COLOR_TEXT_DARK)
    coin_row.add_child(coins_label)

func _build_status_banner(parent: Control) -> void:
    # Compact auto-dismissing toast tucked cleanly below Top-Left (never covers the 3D shop sign!)
    status_banner = _make_modern_card(Vector2(356.0, 34.0), 16, Color(0.99, 0.98, 0.94, 0.92), Color(0.75, 0.85, 0.80, 0.9))
    status_banner.name = "PreviewStatusBanner"
    status_banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
    status_banner.offset_left = 0.0
    status_banner.offset_right = 356.0
    status_banner.offset_top = 80.0
    status_banner.offset_bottom = 114.0
    status_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(status_banner)

    status_banner_label = _make_label("Tap OPEN SHOP to welcome customers", 13, COLOR_TEXT_TEAL)
    status_banner_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    status_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    status_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    status_banner.add_child(status_banner_label)

func _build_reserved_order_area(parent: Control) -> void:
    # Phase 4 OrderBoard container on the upper-left side (hidden when no active orders exist).
    order_board = OrderBoard.new()
    order_board.name = "OrderBoard"
    order_board.set_anchors_preset(Control.PRESET_TOP_LEFT)
    order_board.offset_left = 122.0
    order_board.offset_top = 92.0
    order_board.offset_right = 368.0
    order_board.offset_bottom = 420.0
    order_board.add_theme_constant_override("separation", 6)
    order_board.visible = false
    order_board.mouse_filter = Control.MOUSE_FILTER_PASS
    parent.add_child(order_board)

func _build_phase4_overlays(parent: Control) -> void:
    station_action_panel = StationActionPanel.new()
    station_action_panel.name = "StationActionPanel"
    station_action_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    station_action_panel.offset_left = -260.0
    station_action_panel.offset_right = 260.0
    station_action_panel.offset_top = -222.0
    station_action_panel.offset_bottom = -98.0
    parent.add_child(station_action_panel)

    tutorial_overlay = TutorialOverlay.new()
    tutorial_overlay.name = "TutorialOverlay"
    tutorial_overlay.set_anchors_preset(Control.PRESET_CENTER_TOP)
    tutorial_overlay.offset_left = -210.0
    tutorial_overlay.offset_right = 210.0
    tutorial_overlay.offset_top = 122.0
    tutorial_overlay.offset_bottom = 168.0
    parent.add_child(tutorial_overlay)

    day_results_screen = DayResultsScreen.new()
    day_results_screen.name = "DayResultsScreen"
    parent.add_child(day_results_screen)

    settings_panel = SettingsPanel.new()
    settings_panel.name = "SettingsPanel"
    parent.add_child(settings_panel)

    journal_album_screen = JournalAlbumScreen.new()
    journal_album_screen.name = "JournalAlbumScreen"
    parent.add_child(journal_album_screen)

    daily_goals_panel = DailyGoalsPanel.new()
    daily_goals_panel.name = "DailyGoalsPanel"
    parent.add_child(daily_goals_panel)

    story_dialogue_panel = StoryDialoguePanel.new()
    story_dialogue_panel.name = "StoryDialoguePanel"
    parent.add_child(story_dialogue_panel)

    shop_upgrades_panel = ShopUpgradesPanel.new()
    shop_upgrades_panel.name = "ShopUpgradesPanel"
    parent.add_child(shop_upgrades_panel)

    cashier_checkout_panel = CashierCheckoutPanel.new()
    cashier_checkout_panel.name = "CashierCheckoutPanel"
    parent.add_child(cashier_checkout_panel)

func _build_left_goals_button(parent: Control) -> void:
    var left_holder := VBoxContainer.new()
    left_holder.name = "LeftSideBar"
    left_holder.set_anchors_preset(Control.PRESET_CENTER_LEFT)
    left_holder.offset_top = -54.0
    left_holder.offset_bottom = 54.0
    left_holder.offset_right = 112.0
    left_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(left_holder)

    var goals_btn := _make_icon_pill_button(
        "GoalsButton",
        "goals.png",
        "Goals 0/3",
        TEX_BTN_MINT,
        COLOR_TEXT_TEAL,
        "View optional daily goals and rewards"
    )
    goals_progress_label = goals_btn.get_node("PillLabel") as Label
    goals_btn.pressed.connect(func() -> void:
        goals_pressed.emit()
        if daily_goals_panel != null:
            daily_goals_panel.open_goals()
    )
    left_holder.add_child(goals_btn)

    var settings_btn := _make_icon_pill_button(
        "SettingsButton",
        "settings.png",
        "Settings",
        TEX_BTN_TEAL,
        COLOR_TEXT_LIGHT,
        "Audio, Reduced Motion & Tutorial Settings"
    )
    settings_btn.pressed.connect(func() -> void:
        if settings_panel != null:
            settings_panel.open_panel()
    )
    left_holder.add_theme_constant_override("separation", 8)
    left_holder.offset_top = -178.0
    left_holder.offset_bottom = 10.0
    left_holder.add_child(settings_btn)

func _build_mobile_controls(parent: Control) -> void:
    virtual_joystick = ShopVirtualJoystick.new()
    virtual_joystick.name = "VirtualJoystick"
    parent.add_child(virtual_joystick)

    interact_button = ContextualInteractButton.new()
    interact_button.name = "ContextualInteractButton"
    parent.add_child(interact_button)
    _apply_mobile_control_layout()

func _apply_mobile_control_layout() -> void:
    if virtual_joystick == null or interact_button == null:
        return
    var sm := get_node_or_null("/root/SettingsManager")
    var left_handed := false
    if sm != null:
        if "joystick_sensitivity" in sm:
            virtual_joystick.sensitivity = float(sm.joystick_sensitivity)
        if "left_handed_controls" in sm:
            left_handed = bool(sm.left_handed_controls)

    if not left_handed:
        virtual_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
        virtual_joystick.offset_left = 10.0
        virtual_joystick.offset_right = 142.0
        virtual_joystick.offset_top = -142.0
        virtual_joystick.offset_bottom = -10.0

        interact_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        interact_button.offset_left = -118.0
        interact_button.offset_right = -10.0
        interact_button.offset_top = -124.0
        interact_button.offset_bottom = -10.0
    else:
        virtual_joystick.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        virtual_joystick.offset_left = -142.0
        virtual_joystick.offset_right = -10.0
        virtual_joystick.offset_top = -142.0
        virtual_joystick.offset_bottom = -10.0

        interact_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
        interact_button.offset_left = 10.0
        interact_button.offset_right = 118.0
        interact_button.offset_top = -124.0
        interact_button.offset_bottom = -10.0

func _build_right_side_menu(parent: Control) -> void:
    var right_col := VBoxContainer.new()
    right_col.name = "RightSideMenu"
    right_col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
    right_col.offset_left = -108.0
    right_col.offset_right = 0.0
    right_col.offset_top = -255.0
    right_col.offset_bottom = 145.0
    right_col.alignment = BoxContainer.ALIGNMENT_CENTER
    right_col.add_theme_constant_override("separation", 6)
    right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(right_col)

    for item in SIDE_MENU_ITEMS:
        var section_id: String = item["id"]
        var label_text: String = item["label"]
        var icon_file: String = item["icon"]
        var tooltip_text: String = str(item.get("tooltip", label_text))
        var btn := _make_icon_pill_button(
            "SideBtn_" + section_id,
            icon_file,
            label_text,
            TEX_BTN_TEAL,
            COLOR_TEXT_LIGHT,
            tooltip_text
        )
        btn.pressed.connect(_on_side_menu_button_pressed.bind(section_id))
        right_col.add_child(btn)

func _build_bottom_action_bar(parent: Control) -> void:
    var bar := _make_modern_card(Vector2(476.0, 92.0), 26, COLOR_SURFACE_CREAM, COLOR_SURFACE_BORDER)
    bar.name = "BottomActionBar"
    bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    bar.offset_left = -238.0
    bar.offset_right = 238.0
    bar.offset_top = -92.0
    bar.offset_bottom = 0.0
    parent.add_child(bar)

    var margin := _make_margin(bar, 18, 18, 8, 8)
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 10)
    margin.add_child(row)

    for shortcut in BOTTOM_SHORTCUTS:
        var action_id: String = shortcut["id"]
        var label_text: String = shortcut["label"]
        var icon_file: String = shortcut["icon"]
        var tooltip_text: String = str(shortcut.get("tooltip", label_text))

        var btn := Button.new()
        btn.name = "ActionBtn_" + action_id
        btn.custom_minimum_size = Vector2(78.0, 74.0)
        btn.focus_mode = Control.FOCUS_NONE
        btn.tooltip_text = tooltip_text
        _apply_dock_tile_style(btn)
        _bind_button_states(btn)
        btn.pressed.connect(_on_bottom_shortcut_button_pressed.bind(action_id))
        row.add_child(btn)

        var tile_col := VBoxContainer.new()
        tile_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        tile_col.alignment = BoxContainer.ALIGNMENT_CENTER
        tile_col.add_theme_constant_override("separation", 2)
        tile_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
        btn.add_child(tile_col)

        var ico := _make_icon_rect(icon_file, Vector2(44.0, 44.0))
        ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
        tile_col.add_child(ico)

        var micro := _make_label(label_text, 11, COLOR_TEXT_TEAL)
        micro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        micro.mouse_filter = Control.MOUSE_FILTER_IGNORE
        tile_col.add_child(micro)

func _on_side_menu_button_pressed(section_id: String) -> void:
    side_menu_pressed.emit(section_id)


func _on_bottom_shortcut_button_pressed(action_id: String) -> void:
    action_shortcut_pressed.emit(action_id)


func _on_management_action_button_pressed(action_id: String) -> void:
    management_action_requested.emit(action_id)


func _build_coming_soon_modal(parent: Control) -> void:
    coming_soon_overlay = ColorRect.new()
    coming_soon_overlay.name = "ComingSoonOverlay"
    coming_soon_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    coming_soon_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    coming_soon_overlay.color = Color(0.14, 0.2, 0.19, 0.42)
    coming_soon_overlay.visible = false
    parent.add_child(coming_soon_overlay)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    coming_soon_overlay.add_child(center)

    var card := _make_modern_card(Vector2(476.0, 340.0), 24, Color(1.0, 0.988, 0.957, 0.98), COLOR_SURFACE_BORDER)
    center.add_child(card)

    var margin := _make_margin(card, 28, 28, 22, 20)
    var vbox := VBoxContainer.new()
    vbox.alignment = BoxContainer.ALIGNMENT_CENTER
    vbox.add_theme_constant_override("separation", 12)
    margin.add_child(vbox)

    coming_soon_title = _make_label("Feature Preview", 22, COLOR_TEXT_TEAL)
    coming_soon_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vbox.add_child(coming_soon_title)

    coming_soon_body = _make_label("", 15, COLOR_TEXT_DARK)
    coming_soon_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    coming_soon_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    vbox.add_child(coming_soon_body)

    feature_action_container = VBoxContainer.new()
    feature_action_container.name = "FeatureActionContainer"
    feature_action_container.alignment = BoxContainer.ALIGNMENT_CENTER
    feature_action_container.add_theme_constant_override("separation", 6)
    vbox.add_child(feature_action_container)

    var close_btn := Button.new()
    close_btn.name = "ModalCloseButton"
    close_btn.custom_minimum_size = Vector2(148.0, 48.0)
    close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    close_btn.focus_mode = Control.FOCUS_NONE
    _apply_pill_button_style(close_btn, COLOR_TEAL_PILL, 16)
    _bind_button_states(close_btn)
    close_btn.pressed.connect(hide_coming_soon)
    vbox.add_child(close_btn)

    var close_lbl := _make_label("Got it", 15, COLOR_TEXT_LIGHT)
    close_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    close_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    close_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    close_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    close_btn.add_child(close_lbl)

func _make_icon_pill_button(
    btn_name: String,
    icon_file: String,
    pill_text: String,
    pill_texture_path: String,
    text_color: Color,
    tooltip: String
) -> TextureButton:
    var btn := TextureButton.new()
    btn.name = btn_name
    btn.custom_minimum_size = Vector2(102.0, 82.0)
    btn.tooltip_text = tooltip
    _bind_button_states(btn)

    var icon_badge := _make_modern_card(Vector2(54.0, 54.0), 18, Color(1.0, 0.992, 0.968, 0.95), COLOR_SURFACE_BORDER)
    icon_badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
    icon_badge.offset_left = -27.0
    icon_badge.offset_right = 27.0
    icon_badge.offset_top = 0.0
    icon_badge.offset_bottom = 54.0
    icon_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    btn.add_child(icon_badge)

    var icon_rect := _make_icon_rect(icon_file, Vector2(40.0, 40.0))
    icon_rect.set_anchors_preset(Control.PRESET_CENTER)
    icon_rect.offset_left = -20.0
    icon_rect.offset_right = 20.0
    icon_rect.offset_top = -20.0
    icon_rect.offset_bottom = 20.0
    icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon_badge.add_child(icon_rect)

    var is_mint := pill_texture_path == TEX_BTN_MINT
    var pill_bg_color := COLOR_MINT_PILL if is_mint else COLOR_TEAL_PILL
    var pill_border_color := Color("#78b39d") if is_mint else Color("#1c4a43")
    var pill_bg := _make_modern_card(Vector2(102.0, 30.0), 14, pill_bg_color, pill_border_color)
    pill_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    pill_bg.offset_top = -30.0
    pill_bg.offset_bottom = 0.0
    pill_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    btn.add_child(pill_bg)

    var pill_lbl := _make_label(pill_text, 13, text_color)
    pill_lbl.name = "PillLabel"
    pill_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    pill_lbl.offset_top = -30.0
    pill_lbl.offset_bottom = 0.0
    pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    pill_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    btn.add_child(pill_lbl)

    return btn

func _make_modern_card(min_size: Vector2, radius: int, bg_color: Color, border_color: Color) -> PanelContainer:
    var card := PanelContainer.new()
    card.custom_minimum_size = min_size
    var style := StyleBoxFlat.new()
    style.bg_color = bg_color
    style.border_color = border_color
    style.set_border_width_all(2)
    style.set_corner_radius_all(radius)
    style.shadow_color = COLOR_SHADOW_SOFT
    style.shadow_size = 10
    style.shadow_offset = Vector2(0, 4)
    card.add_theme_stylebox_override("panel", style)
    return card

func _apply_pill_button_style(btn: Button, base_color: Color, radius: int = 16) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = base_color
    normal.border_color = base_color.darkened(0.22)
    normal.border_width_left = 1
    normal.border_width_top = 1
    normal.border_width_right = 1
    normal.border_width_bottom = 3
    normal.set_corner_radius_all(radius)
    normal.shadow_color = COLOR_SHADOW_SOFT
    normal.shadow_size = 6
    normal.shadow_offset = Vector2(0, 3)

    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = base_color.lightened(0.08)

    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = base_color.darkened(0.12)
    pressed.border_width_top = 2
    pressed.border_width_bottom = 1
    pressed.shadow_size = 2

    btn.add_theme_stylebox_override("normal", normal)
    btn.add_theme_stylebox_override("hover", hover)
    btn.add_theme_stylebox_override("pressed", pressed)
    btn.add_theme_stylebox_override("focus", hover)

func _apply_dock_tile_style(btn: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.95, 0.92, 0.86, 0.45)
    normal.border_color = Color(0.84, 0.78, 0.68, 0.55)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(18)

    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.85, 0.94, 0.90, 0.85)
    hover.border_color = Color("#5aa58e")

    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color(0.76, 0.89, 0.84, 0.92)
    pressed.border_color = Color("#3a806b")

    btn.add_theme_stylebox_override("normal", normal)
    btn.add_theme_stylebox_override("hover", hover)
    btn.add_theme_stylebox_override("pressed", pressed)
    btn.add_theme_stylebox_override("focus", hover)

func _make_pill_panel(tex_path: String, min_size: Vector2) -> TextureRect:
    var panel := TextureRect.new()
    panel.texture = load(tex_path) as Texture2D
    panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    panel.stretch_mode = TextureRect.STRETCH_SCALE
    panel.custom_minimum_size = min_size
    return panel

func _make_margin(parent: Control, left: int, right: int, top: int, bottom: int) -> MarginContainer:
    var m := MarginContainer.new()
    m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    m.add_theme_constant_override("margin_left", left)
    m.add_theme_constant_override("margin_right", right)
    m.add_theme_constant_override("margin_top", top)
    m.add_theme_constant_override("margin_bottom", bottom)
    parent.add_child(m)
    return m

func _make_icon_rect(icon_file: String, icon_size: Vector2) -> TextureRect:
    var rect := TextureRect.new()
    rect.texture = load(ICON_DIR + icon_file) as Texture2D
    rect.custom_minimum_size = icon_size
    rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    return rect

func _make_label(text_value: String, font_size: int, color: Color) -> Label:
    var lbl := Label.new()
    lbl.text = text_value
    lbl.add_theme_font_size_override("font_size", font_size)
    lbl.add_theme_color_override("font_color", color)
    return lbl

func _bind_button_states(btn: BaseButton) -> void:
    UIMotion.bind_tactile_button(btn, true)
    btn.mouse_entered.connect(func() -> void:
        if not btn.disabled:
            btn.modulate = Color(1.06, 1.06, 1.06, 1.0)
    )
    btn.mouse_exited.connect(func() -> void:
        btn.modulate = Color(0.65, 0.65, 0.65, 0.72) if btn.disabled else Color.WHITE
    )
    btn.focus_entered.connect(func() -> void:
        if not btn.disabled:
            btn.modulate = Color(1.06, 1.06, 1.06, 1.0)
    )
    btn.focus_exited.connect(func() -> void:
        btn.modulate = Color(0.65, 0.65, 0.65, 0.72) if btn.disabled else Color.WHITE
    )
    btn.button_down.connect(func() -> void:
        if not btn.disabled:
            btn.modulate = Color(0.86, 0.86, 0.86, 1.0)
    )
    btn.button_up.connect(func() -> void:
        btn.modulate = Color(0.65, 0.65, 0.65, 0.72) if btn.disabled else Color.WHITE
    )

func _on_open_shop_pressed() -> void:
    set_shop_open_visual(not shop_is_open)
    open_shop_toggled.emit(shop_is_open)
