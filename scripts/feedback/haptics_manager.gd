class_name HapticsManager
extends RefCounted

## Safe, optional light haptic feedback helper.
## Respects SettingsManager.vibration_enabled and silently no-ops on desktop/unsupported devices.

static func tap_light(tree: SceneTree) -> bool:
    return _vibrate(tree, 18)

static func task_complete(tree: SceneTree) -> bool:
    return _vibrate(tree, 28)

static func combo_celebration(tree: SceneTree) -> bool:
    return _vibrate(tree, 45)

static func _vibrate(tree: SceneTree, duration_ms: int) -> bool:
    if tree == null:
        return false
    var sm := tree.root.get_node_or_null("SettingsManager")
    if sm != null and not bool(sm.vibration_enabled):
        return false
    if not (OS.has_feature("android") or OS.has_feature("ios")):
        return false # No-op on desktop/editor.
    Input.vibrate_handheld(duration_ms)
    return true
