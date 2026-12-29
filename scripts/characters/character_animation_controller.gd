class_name CharacterAnimationController
extends Node

## Reusable Phase 2.5 Animation State Controller for rigged humanoid characters.
## Plays only verified cozy shop clips from mannequin-man.glb / mannequin-woman.glb
## and explicitly excludes combat, death, and workout clips.

enum CozyState {
    IDLE,
    WALK,
    WAVE,
    SITTING,
    PICK_UP,
    THINKING,
    SHRUG,
}

const STATE_TO_CLIPS: Dictionary = {
    CozyState.IDLE: ["Idle"],
    CozyState.WALK: ["Walk"],
    CozyState.WAVE: ["Wave", "Cheering", "Clapping"],
    CozyState.SITTING: ["Sitting Idle"],
    CozyState.PICK_UP: ["Pick Up"],
    CozyState.THINKING: ["Thinking", "Look Around", "Talking On Phone"],
    CozyState.SHRUG: ["Shrug"],
}

const EXCLUDED_CLIPS: Array[String] = [
    "Block", "Death", "Fight Idle", "Hit Reaction", "Kick", "Punch",
    "Throw", "Lunge", "Plank", "Push Up", "Jumping Jacks", "Squat", "Sneak", "Crouch",
]

var anim_player: AnimationPlayer = null
var current_state: CozyState = CozyState.IDLE
var active_clip: String = ""
var blend_seconds: float = 0.18

func bind_model(model_root: Node) -> bool:
    anim_player = _find_animation_player(model_root)
    return anim_player != null

func set_state(new_state: CozyState) -> bool:
    current_state = new_state
    if anim_player == null:
        active_clip = ""
        return false
    var candidates: Array = STATE_TO_CLIPS.get(new_state, ["Idle"])
    for clip_name in candidates:
        var cname := str(clip_name)
        if EXCLUDED_CLIPS.has(cname):
            continue
        if anim_player.has_animation(cname):
            var anim := anim_player.get_animation(cname)
            if anim != null:
                anim.loop_mode = Animation.LOOP_LINEAR
            anim_player.play(cname, blend_seconds)
            active_clip = cname
            return true
    return false

func get_supported_cozy_clips() -> Array[String]:
    var result: Array[String] = []
    if anim_player == null:
        return result
    for a in anim_player.get_animation_list():
        var cname := str(a)
        if not EXCLUDED_CLIPS.has(cname):
            result.append(cname)
    return result

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node == null:
        return null
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null
