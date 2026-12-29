class_name StoryDialoguePanel
extends ColorRect

## Compact, skippable Phase 6 cozy customer story dialogue panel.
## Advances line by line with Next and Close/Skip buttons; notifies CommunityManager on completion.

signal story_finished(customer_id: String, story_id: String)

var _title_label: Label
var _body_label: Label
var _next_btn: Button
var _customer_id: String = ""
var _story_id: String = ""
var _lines: Array = []
var _line_idx: int = 0

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    color = Color(0.14, 0.2, 0.19, 0.35)
    visible = false
    _build_ui()

func play_story(story_dict: Dictionary) -> void:
    if story_dict.is_empty():
        return
    _customer_id = str(story_dict.get("customer_id", ""))
    _story_id = str(story_dict.get("id", ""))
    _lines = story_dict.get("lines", [])
    _line_idx = 0
    _title_label.text = "%s — %s" % [str(story_dict.get("customer_name", "Neighbor")), str(story_dict.get("title", "Story"))]
    _update_line()
    visible = true
    UIMotion.animate_panel_open(self)

func _build_ui() -> void:
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(540.0, 200.0)
    var st := StyleBoxFlat.new()
    st.bg_color = Color("#fff9ee")
    st.border_color = Color("#79b49d")
    st.set_border_width_all(3)
    st.set_corner_radius_all(20)
    st.content_margin_left = 22
    st.content_margin_right = 22
    st.content_margin_top = 16
    st.content_margin_bottom = 16
    card.add_theme_stylebox_override("panel", st)
    center.add_child(card)

    var vbox := VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 12)
    card.add_child(vbox)

    _title_label = Label.new()
    _title_label.add_theme_font_size_override("font_size", 18)
    _title_label.add_theme_color_override("font_color", Color("#2e5f58"))
    vbox.add_child(_title_label)

    _body_label = Label.new()
    _body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _body_label.custom_minimum_size = Vector2(490.0, 72.0)
    _body_label.add_theme_font_size_override("font_size", 15)
    _body_label.add_theme_color_override("font_color", Color("#4b3d33"))
    vbox.add_child(_body_label)

    var btn_row := HBoxContainer.new()
    btn_row.alignment = BoxContainer.ALIGNMENT_END
    btn_row.add_theme_constant_override("separation", 10)
    vbox.add_child(btn_row)

    var skip_btn := Button.new()
    skip_btn.text = "Close / Skip"
    skip_btn.custom_minimum_size = Vector2(110.0, 42.0)
    UIMotion.bind_tactile_button(skip_btn)
    skip_btn.pressed.connect(_finish)
    btn_row.add_child(skip_btn)

    _next_btn = Button.new()
    _next_btn.text = "Next"
    _next_btn.custom_minimum_size = Vector2(100.0, 42.0)
    UIMotion.bind_tactile_button(_next_btn)
    _next_btn.pressed.connect(_on_next)
    btn_row.add_child(_next_btn)

func _update_line() -> void:
    if _line_idx < _lines.size():
        _body_label.text = str(_lines[_line_idx])
        _next_btn.text = "Done" if _line_idx >= _lines.size() - 1 else "Next"
    else:
        _finish()

func _on_next() -> void:
    _line_idx += 1
    _update_line()

func _finish() -> void:
    visible = false
    if not _story_id.is_empty():
        story_finished.emit(_customer_id, _story_id)
