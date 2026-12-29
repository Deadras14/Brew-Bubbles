class_name UIMotion
extends RefCounted

## Reusable Tween-based UI motion helpers that automatically respect SettingsManager.reduced_motion.
## Never mutates gameplay state or currency.

static func is_reduced_motion(node: Node) -> bool:
    if node == null or node.get_tree() == null:
        return false
    var sm := node.get_tree().root.get_node_or_null("SettingsManager")
    return sm != null and bool(sm.reduced_motion)

static func bind_tactile_button(btn: BaseButton, play_tap_sfx: bool = true) -> void:
    if btn == null:
        return
    btn.button_down.connect(func() -> void:
        if btn.disabled:
            return
        if not is_reduced_motion(btn):
            btn.pivot_offset = btn.size * 0.5
            var tw := btn.create_tween()
            tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        if play_tap_sfx and btn.get_tree() != null:
            var am := btn.get_tree().root.get_node_or_null("AudioManager")
            if am != null:
                am.play_event("ui_button_pressed")
            HapticsManager.tap_light(btn.get_tree())
    )
    btn.button_up.connect(func() -> void:
        if is_reduced_motion(btn):
            btn.scale = Vector2.ONE
            return
        btn.pivot_offset = btn.size * 0.5
        var tw := btn.create_tween()
        tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    )

static func animate_card_enter(ctrl: Control) -> void:
    if ctrl == null:
        return
    if is_reduced_motion(ctrl):
        ctrl.modulate.a = 1.0
        return
    ctrl.modulate.a = 0.0
    var tw := ctrl.create_tween()
    tw.tween_property(ctrl, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func animate_panel_open(ctrl: Control) -> void:
    if ctrl == null:
        return
    ctrl.visible = true
    if is_reduced_motion(ctrl):
        ctrl.modulate.a = 1.0
        return
    ctrl.modulate.a = 0.0
    var tw := ctrl.create_tween()
    tw.tween_property(ctrl, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
