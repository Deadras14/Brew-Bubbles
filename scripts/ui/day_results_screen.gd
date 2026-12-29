class_name DayResultsScreen
extends ColorRect

## Friendly rounded end-of-day results screen for Sampay & Kape.

signal next_day_requested()

var _title_label: Label
var _stats_label: Label
var _unlock_label: Label

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    color = Color(0.14, 0.21, 0.19, 0.50)
    visible = false
    _build_ui()

func show_results(summary: Dictionary) -> void:
    _title_label.text = "Day %d Complete!" % int(summary.get("day", 1))
    _stats_label.text = (
        "Laundry Orders Completed:  %d\n"
        + "Coffee Orders Completed:   %d\n"
        + "Combined Customers Served: %d\n"
        + "Combo Bonuses Earned:      +%d S-Coins\n"
        + "Supply Restock Costs:      -%d S-Coins\n"
        + "Cancelled / Expired:       %d\n"
        + "Net S-Coins Earned Today:   %d S-Coins\n"
        + "Total Balance:             %d S-Coins"
    ) % [
        int(summary.get("laundry_completed", 0)),
        int(summary.get("coffee_completed", 0)),
        int(summary.get("combo_customers", 0)),
        int(summary.get("combo_bonuses", 0)),
        int(summary.get("supply_expenses", 0)),
        int(summary.get("cancelled_orders", 0)),
        int(summary.get("net_earned", 0)),
        int(summary.get("total_coins", 0)),
    ]
    _unlock_label.text = str(summary.get("unlock_preview", ""))
    visible = true

func _build_ui() -> void:
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(500.0, 430.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#fff8ea")
    style.border_color = Color("#b99c74")
    style.set_border_width_all(3)
    style.set_corner_radius_all(22)
    style.content_margin_left = 28
    style.content_margin_right = 28
    style.content_margin_top = 24
    style.content_margin_bottom = 24
    card.add_theme_stylebox_override("panel", style)
    center.add_child(card)

    var col := VBoxContainer.new()
    col.alignment = BoxContainer.ALIGNMENT_CENTER
    col.add_theme_constant_override("separation", 12)
    card.add_child(col)

    var logo_tex := load("res://assets/ui/branding/brew_and_bubbles_logo.png") as Texture2D
    if logo_tex != null:
        var logo_rect := TextureRect.new()
        logo_rect.name = "GameLogo"
        logo_rect.texture = logo_tex
        logo_rect.custom_minimum_size = Vector2(160.0, 116.0)
        logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        logo_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        col.add_child(logo_rect)

    _title_label = Label.new()
    _title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title_label.add_theme_font_size_override("font_size", 26)
    _title_label.add_theme_color_override("font_color", Color("#2e5f58"))
    col.add_child(_title_label)

    _stats_label = Label.new()
    _stats_label.add_theme_font_size_override("font_size", 16)
    _stats_label.add_theme_color_override("font_color", Color("#4b3d33"))
    col.add_child(_stats_label)

    _unlock_label = Label.new()
    _unlock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _unlock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _unlock_label.add_theme_font_size_override("font_size", 15)
    _unlock_label.add_theme_color_override("font_color", Color("#3b7c69"))
    col.add_child(_unlock_label)

    var next_btn := Button.new()
    next_btn.name = "StartNextDayButton"
    next_btn.text = "Start Next Day"
    next_btn.custom_minimum_size = Vector2(210.0, 56.0)
    next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    next_btn.add_theme_font_size_override("font_size", 18)
    next_btn.add_theme_color_override("font_color", Color.WHITE)
    var bstyle := StyleBoxFlat.new()
    bstyle.bg_color = Color("#4d977e")
    bstyle.border_color = Color("#397862")
    bstyle.set_border_width_all(2)
    bstyle.set_corner_radius_all(18)
    next_btn.add_theme_stylebox_override("normal", bstyle)
    next_btn.pressed.connect(func() -> void:
        visible = false
        next_day_requested.emit()
    )
    col.add_child(next_btn)
