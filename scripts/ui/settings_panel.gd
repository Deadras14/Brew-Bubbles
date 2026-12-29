class_name SettingsPanel
extends ColorRect

## Accessibility, Audio, Comfort & Tutorial Replay Settings Panel (Phase 5).
## Reads and persists preferences immediately through SettingsManager.

signal replay_tutorial_requested()

var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _ui_sfx_check: CheckButton
var _vibration_check: CheckButton
var _reduced_motion_check: CheckButton
var _reduced_particles_check: CheckButton
var _disable_tutorial_check: CheckButton

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    color = Color(0.14, 0.21, 0.19, 0.48)
    visible = false
    _build_ui()

func open_panel() -> void:
    _sync_from_manager()
    visible = true
    UIMotion.animate_panel_open(self)

func close_panel() -> void:
    visible = false

func _sync_from_manager() -> void:
    var sm := get_node_or_null("/root/SettingsManager")
    if sm == null:
        return
    _master_slider.set_value_no_signal(float(sm.master_volume))
    _music_slider.set_value_no_signal(float(sm.music_volume))
    _sfx_slider.set_value_no_signal(float(sm.sfx_volume))
    _ui_sfx_check.set_pressed_no_signal(bool(sm.ui_sounds_enabled))
    _vibration_check.set_pressed_no_signal(bool(sm.vibration_enabled))
    _reduced_motion_check.set_pressed_no_signal(bool(sm.reduced_motion))
    _reduced_particles_check.set_pressed_no_signal(bool(sm.reduced_particles))
    _disable_tutorial_check.set_pressed_no_signal(bool(sm.tutorials_disabled))

func _commit_to_manager() -> void:
    var sm := get_node_or_null("/root/SettingsManager")
    if sm == null:
        return
    sm.master_volume = _master_slider.value
    sm.music_volume = _music_slider.value
    sm.sfx_volume = _sfx_slider.value
    sm.ui_sounds_enabled = _ui_sfx_check.button_pressed
    sm.vibration_enabled = _vibration_check.button_pressed
    sm.reduced_motion = _reduced_motion_check.button_pressed
    sm.reduced_particles = _reduced_particles_check.button_pressed
    sm.tutorials_disabled = _disable_tutorial_check.button_pressed
    sm.apply_and_save()

func _build_ui() -> void:
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(490.0, 500.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#fff9ec")
    style.border_color = Color("#b99c74")
    style.set_border_width_all(3)
    style.set_corner_radius_all(22)
    style.content_margin_left = 26
    style.content_margin_right = 26
    style.content_margin_top = 20
    style.content_margin_bottom = 20
    card.add_theme_stylebox_override("panel", style)
    center.add_child(card)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 9)
    card.add_child(col)

    var logo_tex := load("res://assets/ui/branding/brew_and_bubbles_logo.png") as Texture2D
    if logo_tex != null:
        var logo_rect := TextureRect.new()
        logo_rect.name = "GameLogo"
        logo_rect.texture = logo_tex
        logo_rect.custom_minimum_size = Vector2(138.0, 100.0)
        logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        logo_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        col.add_child(logo_rect)

    var title := Label.new()
    title.text = "Settings & Comfort"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("#2e5f58"))
    col.add_child(title)

    _master_slider = _add_slider_row(col, "Master Volume")
    _music_slider = _add_slider_row(col, "Music Volume")
    _sfx_slider = _add_slider_row(col, "SFX Volume")
    _ui_sfx_check = _add_toggle_row(col, "UI Tap Sounds")
    _vibration_check = _add_toggle_row(col, "Light Haptic Vibration (Mobile)")
    _reduced_motion_check = _add_toggle_row(col, "Reduced Motion")
    _reduced_particles_check = _add_toggle_row(col, "Reduced Particles")
    _disable_tutorial_check = _add_toggle_row(col, "Disable Tutorial Tips")

    var btn_row := HBoxContainer.new()
    btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
    btn_row.add_theme_constant_override("separation", 12)
    col.add_child(btn_row)

    var replay_btn := Button.new()
    replay_btn.name = "ReplayTutorialButton"
    replay_btn.text = "Replay Tutorial"
    replay_btn.custom_minimum_size = Vector2(170.0, 52.0)
    _style_button(replay_btn, Color("#d8ece2"), Color("#2e5f58"))
    UIMotion.bind_tactile_button(replay_btn)
    replay_btn.pressed.connect(func() -> void:
        close_panel()
        replay_tutorial_requested.emit()
    )
    btn_row.add_child(replay_btn)

    var close_btn := Button.new()
    close_btn.name = "CloseSettingsButton"
    close_btn.text = "Done"
    close_btn.custom_minimum_size = Vector2(140.0, 52.0)
    _style_button(close_btn, Color("#4d977e"), Color.WHITE)
    UIMotion.bind_tactile_button(close_btn)
    close_btn.pressed.connect(close_panel)
    btn_row.add_child(close_btn)

func _add_slider_row(parent: VBoxContainer, label_text: String) -> HSlider:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    parent.add_child(row)
    var lbl := Label.new()
    lbl.text = label_text
    lbl.custom_minimum_size = Vector2(160.0, 0.0)
    lbl.add_theme_font_size_override("font_size", 15)
    lbl.add_theme_color_override("font_color", Color("#4b3d33"))
    row.add_child(lbl)

    var s := HSlider.new()
    s.min_value = 0.0
    s.max_value = 1.0
    s.step = 0.05
    s.value = 0.85
    s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    s.value_changed.connect(func(_v: float) -> void:
        _commit_to_manager()
    )
    row.add_child(s)
    return s

func _add_toggle_row(parent: VBoxContainer, label_text: String) -> CheckButton:
    var cb := CheckButton.new()
    cb.text = label_text
    cb.add_theme_font_size_override("font_size", 15)
    var dark := Color("#4b3d33")
    cb.add_theme_color_override("font_color", dark)
    cb.add_theme_color_override("font_pressed_color", dark)
    cb.add_theme_color_override("font_hover_color", dark)
    cb.add_theme_color_override("font_hover_pressed_color", dark)
    cb.add_theme_color_override("font_focus_color", dark)
    cb.toggled.connect(func(_on: bool) -> void:
        _commit_to_manager()
    )
    parent.add_child(cb)
    return cb

func _style_button(btn: Button, bg: Color, text_col: Color) -> void:
    btn.add_theme_font_size_override("font_size", 16)
    btn.add_theme_color_override("font_color", text_col)
    btn.add_theme_color_override("font_hover_color", text_col)
    btn.add_theme_color_override("font_pressed_color", text_col)
    var st := StyleBoxFlat.new()
    st.bg_color = bg
    st.border_color = bg.darkened(0.18)
    st.set_border_width_all(2)
    st.set_corner_radius_all(16)
    btn.add_theme_stylebox_override("normal", st)
    var hov := st.duplicate() as StyleBoxFlat
    hov.bg_color = bg.lightened(0.06)
    btn.add_theme_stylebox_override("hover", hov)
    btn.add_theme_stylebox_override("pressed", st)
