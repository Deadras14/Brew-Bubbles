class_name CharacterActor
extends CharacterBody3D

## Base actor for Sampay & Kape characters.
## Automatically uses REAL Skeleton3D + AnimationPlayer clips when present (e.g. mannequin-man.glb
## and mannequin-woman.glb with 36 clips — using only safe cozy shop clips, never combat/death).
## Falls back cleanly to safe transform-based placeholder motion if an unrigged static GLB is assigned.

enum AnimState {
    IDLE,
    WALK,
    CARRY_BASKET,
    CARRY_CUP,
    WORK,
    SIT,
    HAPPY,
    WAITING,
    DISAPPOINTED,
}

# Safe cozy clip mapping for rigged mannequin GLBs (never uses combat/death clips).
const RIGGED_CLIP_MAP: Dictionary = {
    AnimState.IDLE: ["Idle"],
    AnimState.WALK: ["Walk"],
    AnimState.CARRY_BASKET: ["Walk"],
    AnimState.CARRY_CUP: ["Walk"],
    AnimState.WORK: ["Pick Up", "Wave", "Idle"],
    AnimState.SIT: ["Sitting Idle", "Idle"],
    AnimState.HAPPY: ["Wave", "Cheering", "Clapping", "Idle"],
    AnimState.WAITING: ["Thinking", "Look Around", "Idle"],
    AnimState.DISAPPOINTED: ["Shrug", "Idle"],
}

@export_file("*.glb") var model_path: String = ""
@export var display_name: String = ""
@export_range(1.20, 1.85, 0.01) var target_height: float = 1.70
@export var outfit_tint: Color = Color.WHITE
@export var outfit_material: Material = null
@export var show_name_label: bool = false
@export var enable_idle_bob: bool = true
@export_range(0.0, 0.025, 0.001) var bob_amplitude: float = 0.008
@export_range(0.5, 4.0, 0.1) var bob_speed: float = 1.6
## The supplied human-chibi GLBs place their facial meshes toward local -Z.
## The controller faces actors along local +Z, so rotate only the visual model by 180 degrees.
@export_range(-180.0, 180.0, 1.0) var model_forward_yaw_degrees: float = 180.0
@export_range(0.0, 0.02, 0.001) var walk_bob_amplitude: float = 0.006

@onready var model_pivot: Node3D = $ModelPivot
@onready var name_label: Label3D = $NameLabel
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

var anim_state: AnimState = AnimState.IDLE
var has_skeletal_rig: bool = false
var active_clip_name: String = ""

var _anim_time: float = 0.0
var _base_pivot_y: float = 0.0
var _loaded_model: Node3D = null
var _anim_player: AnimationPlayer = null
var _carry_anchor: Node3D = null
var _carried_prop: Node3D = null
var _reaction_root: Node3D = null
var _reaction_icon: Sprite3D = null
var _reaction_label: Label3D = null
var _reaction_timer: float = 0.0
var _limb_pivots: Array[Dictionary] = []

func _ready() -> void:
    _anim_time = fmod(absf(position.x * 1.37 + position.z * 2.11), TAU)
    _ensure_helper_nodes()
    _load_character_model()
    _configure_label()
    _configure_collision()
    _play_rigged_clip_for_state(anim_state)

func _process(delta: float) -> void:
    if _reaction_timer > 0.0:
        _reaction_timer -= delta
        if _reaction_timer <= 0.0 and _reaction_root != null:
            _reaction_root.visible = false

    if _loaded_model == null:
        return

    # Only use procedural root bob for static, unrigged fallback models.
    if not has_skeletal_rig:
        _anim_time += delta
        _update_procedural_motion(delta)

func set_anim_state(new_state: AnimState) -> void:
    if anim_state == new_state:
        return
    anim_state = new_state
    if new_state == AnimState.WALK or new_state == AnimState.CARRY_BASKET or new_state == AnimState.CARRY_CUP or new_state == AnimState.WORK:
        _anim_time = 0.0
    _update_carried_prop()
    if has_skeletal_rig:
        _play_rigged_clip_for_state(new_state)

func show_reaction(text_value: String, icon_path: String = "", duration: float = 2.2) -> void:
    _ensure_helper_nodes()
    _reaction_label.text = text_value
    if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
        _reaction_icon.texture = load(icon_path) as Texture2D
        _reaction_icon.visible = true
    else:
        _reaction_icon.visible = false
    _reaction_root.position = Vector3(0.0, target_height + 0.42, 0.0)
    _reaction_root.visible = true
    _reaction_timer = duration

func hide_reaction() -> void:
    if _reaction_root != null:
        _reaction_root.visible = false
    _reaction_timer = 0.0

func face_point(world_target: Vector3, weight: float = 1.0) -> void:
    var dir := world_target - global_position
    dir.y = 0.0
    if dir.length_squared() < 0.0004:
        return
    var desired_yaw := atan2(dir.x, dir.z)
    if weight >= 1.0:
        rotation.y = desired_yaw
    else:
        rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(weight, 0.0, 1.0))

func set_character(new_model_path: String, new_display_name: String, new_height: float = 1.70, show_label: bool = false, tint: Color = Color.WHITE) -> void:
    model_path = new_model_path
    display_name = new_display_name
    target_height = new_height
    show_name_label = show_label
    outfit_tint = tint
    if is_node_ready():
        _load_character_model()
        _configure_label()
        _configure_collision()
        _play_rigged_clip_for_state(anim_state)

func get_world_height() -> float:
    if _loaded_model == null:
        return 0.0
    var aabb := _compute_local_aabb(_loaded_model)
    return aabb.size.y * _loaded_model.scale.y

func _play_rigged_clip_for_state(state: AnimState) -> void:
    if _anim_player == null:
        active_clip_name = ""
        return
    var candidates: Array = RIGGED_CLIP_MAP.get(state, ["Idle"])
    for clip_name in candidates:
        if _anim_player.has_animation(clip_name):
            var anim := _anim_player.get_animation(clip_name)
            if anim != null:
                anim.loop_mode = Animation.LOOP_LINEAR
            _anim_player.play(clip_name, 0.18)
            active_clip_name = clip_name
            return

func _update_procedural_motion(delta: float) -> void:
    # The supplied human-like chibi GLBs have separate static mesh parts,
    # not a Skeleton3D. Use restrained split-mesh limb pivots where the
    # model contains clear left/right arm and leg pieces. This is procedural
    # mesh-part motion, not a skeletal animation clip.
    var walking := anim_state == AnimState.WALK or anim_state == AnimState.CARRY_BASKET or anim_state == AnimState.CARRY_CUP
    var carrying := anim_state == AnimState.CARRY_BASKET or anim_state == AnimState.CARRY_CUP
    var working := anim_state == AnimState.WORK
    var blend := clampf(delta * 14.0, 0.0, 1.0)

    if walking and not _limb_pivots.is_empty():
        var gait_phase := _anim_time * 7.2
        for entry in _limb_pivots:
            var pivot := entry.get("pivot") as Node3D
            if pivot == null or not is_instance_valid(pivot):
                continue
            var side := int(entry.get("side", 1))
            var side_phase := PI if side > 0 else 0.0
            var kind := str(entry.get("kind", ""))
            if kind == "leg":
                var swing := sin(gait_phase + side_phase)
                pivot.rotation = Vector3(swing * 0.34, 0.0, 0.0)
            elif carrying:
                # Hold arms forward to support the carried basket or cup while walking.
                var carry_bob := sin(gait_phase * 2.0) * 0.04
                pivot.rotation = Vector3(-0.68 + carry_bob, 0.0, float(side) * 0.10)
            else:
                var swing := sin(gait_phase + side_phase)
                pivot.rotation = Vector3(swing * -0.24, 0.0, 0.0)
        model_pivot.position.y = _base_pivot_y + absf(sin(gait_phase)) * walk_bob_amplitude
        model_pivot.rotation = Vector3.ZERO
        return

    if working:
        var work_phase := _anim_time * 9.5
        for entry in _limb_pivots:
            var pivot := entry.get("pivot") as Node3D
            if pivot == null or not is_instance_valid(pivot):
                continue
            var side := int(entry.get("side", 1))
            var kind := str(entry.get("kind", ""))
            if kind == "arm":
                var side_phase := PI if side > 0 else 0.0
                var reach_x := -0.78 + sin(work_phase + side_phase) * 0.28
                var sway_z := float(side) * (0.14 + sin(_anim_time * 4.8) * 0.06)
                pivot.rotation = pivot.rotation.lerp(Vector3(reach_x, 0.0, sway_z), blend)
            else:
                pivot.rotation = pivot.rotation.lerp(Vector3.ZERO, blend)
        # Rhythmic cozy work bob and gentle forward lean toward the station.
        model_pivot.position.y = _base_pivot_y + absf(sin(work_phase)) * 0.014
        model_pivot.rotation = Vector3(0.06, sin(_anim_time * 4.75) * 0.045, 0.0)
        return

    # Return limb pivots smoothly to rest when not walking or working.
    for entry in _limb_pivots:
        var limb_pivot := entry.get("pivot") as Node3D
        if limb_pivot != null and is_instance_valid(limb_pivot):
            limb_pivot.rotation = limb_pivot.rotation.lerp(Vector3.ZERO, blend)

    match anim_state:
        AnimState.IDLE:
            model_pivot.position.y = _base_pivot_y + (sin(_anim_time * bob_speed) * bob_amplitude if enable_idle_bob else 0.0)
            model_pivot.rotation = Vector3.ZERO
        AnimState.WALK, AnimState.CARRY_BASKET, AnimState.CARRY_CUP:
            model_pivot.position.y = _base_pivot_y + absf(sin(_anim_time * 7.2)) * walk_bob_amplitude
            model_pivot.rotation = Vector3.ZERO
        AnimState.SIT:
            model_pivot.position.y = _base_pivot_y
            model_pivot.rotation = Vector3.ZERO
        AnimState.HAPPY:
            model_pivot.position.y = _base_pivot_y + absf(sin(_anim_time * 5.5)) * 0.014
            model_pivot.rotation = Vector3(0.0, 0.0, sin(_anim_time * 5.5) * 0.04)
        AnimState.WAITING:
            model_pivot.position.y = _base_pivot_y
            model_pivot.rotation = Vector3.ZERO
        AnimState.DISAPPOINTED:
            model_pivot.position.y = _base_pivot_y
            model_pivot.rotation = Vector3.ZERO


func _setup_procedural_limb_pivots(model_root: Node3D) -> void:
    _limb_pivots.clear()
    var mesh_nodes := _find_mesh_instances(model_root)
    if mesh_nodes.size() < 8:
        return

    var candidates: Array[Dictionary] = []
    var root_inverse := model_root.global_transform.affine_inverse()
    for mi in mesh_nodes:
        if mi.mesh == null:
            continue
        var root_local_transform := root_inverse * mi.global_transform
        var local_bounds: AABB = root_local_transform * mi.get_aabb()
        var center := local_bounds.get_center()
        var size := local_bounds.size
        candidates.append({
            "mesh": mi,
            "bounds": local_bounds,
            "center": center,
            "size": size,
        })

    var used_ids: Dictionary = {}
    for side in [-1, 1]:
        # Leg and foot pieces are separate mesh nodes in the supplied chibi
        # GLBs. Select only bilateral pieces in the lower-body region.
        var leg_main: Dictionary = {}
        var foot_piece: Dictionary = {}
        var best_leg_score := INF
        for item in candidates:
            var c: Vector3 = item["center"]
            var s: Vector3 = item["size"]
            var mi := item["mesh"] as MeshInstance3D
            if mi == null or used_ids.has(mi.get_instance_id()):
                continue
            if signf(c.x) != float(side):
                continue
            if absf(c.x) < 0.06 or absf(c.x) > 0.26:
                continue
            if c.y >= 0.22 and c.y <= 0.52 and s.y >= 0.20 and s.y <= 0.42 and s.x <= 0.32 and s.z <= 0.30:
                var score := absf(c.y - 0.34) + absf(s.y - 0.31) * 0.25
                if score < best_leg_score:
                    best_leg_score = score
                    leg_main = item
            elif c.y >= 0.035 and c.y <= 0.23 and s.y >= 0.10 and s.z >= 0.20:
                if foot_piece.is_empty() or s.z > float((foot_piece["size"] as Vector3).z):
                    foot_piece = item

        if not leg_main.is_empty():
            var leg_meshes: Array[MeshInstance3D] = [leg_main["mesh"] as MeshInstance3D]
            used_ids[(leg_main["mesh"] as MeshInstance3D).get_instance_id()] = true
            if not foot_piece.is_empty():
                var foot_mesh := foot_piece["mesh"] as MeshInstance3D
                leg_meshes.append(foot_mesh)
                used_ids[foot_mesh.get_instance_id()] = true
            var leg_bounds: AABB = leg_main["bounds"]
            var leg_center: Vector3 = leg_main["center"]
            var leg_joint := Vector3(leg_center.x, leg_bounds.position.y + leg_bounds.size.y * 0.88, leg_center.z)
            _create_procedural_limb_pivot(model_root, leg_meshes, leg_joint, side, "leg")

        # Arm and hand pieces are separate in the same supplied model family.
        var arm_main: Dictionary = {}
        var hand_piece: Dictionary = {}
        var best_arm_score := INF
        for item in candidates:
            var c: Vector3 = item["center"]
            var s: Vector3 = item["size"]
            var mi := item["mesh"] as MeshInstance3D
            if mi == null or used_ids.has(mi.get_instance_id()):
                continue
            if signf(c.x) != float(side):
                continue
            if absf(c.x) < 0.24 or absf(c.x) > 0.48:
                continue
            if c.y >= 0.60 and c.y <= 1.00 and s.y >= 0.22 and s.y <= 0.62 and s.x <= 0.30 and s.z <= 0.30:
                var score := absf(c.y - 0.80) + absf(s.y - 0.36) * 0.25
                if score < best_arm_score:
                    best_arm_score = score
                    arm_main = item
            elif c.y >= 0.43 and c.y <= 0.68 and s.y >= 0.12 and s.y <= 0.25 and s.x <= 0.25:
                if hand_piece.is_empty() or s.x > float((hand_piece["size"] as Vector3).x):
                    hand_piece = item

        if not arm_main.is_empty():
            var arm_meshes: Array[MeshInstance3D] = [arm_main["mesh"] as MeshInstance3D]
            used_ids[(arm_main["mesh"] as MeshInstance3D).get_instance_id()] = true
            if not hand_piece.is_empty():
                var hand_mesh := hand_piece["mesh"] as MeshInstance3D
                arm_meshes.append(hand_mesh)
                used_ids[hand_mesh.get_instance_id()] = true
            var arm_bounds: AABB = arm_main["bounds"]
            var arm_center: Vector3 = arm_main["center"]
            var arm_joint := Vector3(arm_center.x, arm_bounds.position.y + arm_bounds.size.y * 0.88, arm_center.z)
            _create_procedural_limb_pivot(model_root, arm_meshes, arm_joint, side, "arm")

    # Avoid partial gait. If either side of a limb pair is missing, remove
    # the corresponding pivots and use stable grounded movement instead.
    var left_leg := false
    var right_leg := false
    var left_arm := false
    var right_arm := false
    for entry in _limb_pivots:
        var side := int(entry.get("side", 0))
        var kind := str(entry.get("kind", ""))
        if kind == "leg" and side < 0: left_leg = true
        if kind == "leg" and side > 0: right_leg = true
        if kind == "arm" and side < 0: left_arm = true
        if kind == "arm" and side > 0: right_arm = true
    if not (left_leg and right_leg):
        _remove_procedural_pivots_of_kind(model_root, "leg")
    if not (left_arm and right_arm):
        _remove_procedural_pivots_of_kind(model_root, "arm")


func _create_procedural_limb_pivot(
    model_root: Node3D,
    meshes: Array[MeshInstance3D],
    joint_position: Vector3,
    side: int,
    kind: String
) -> void:
    var pivot := Node3D.new()
    pivot.name = "%s_%s_Pivot" % [kind.capitalize(), "Left" if side < 0 else "Right"]
    pivot.position = joint_position
    model_root.add_child(pivot)
    for mi in meshes:
        if mi == null or not is_instance_valid(mi):
            continue
        var old_local := model_root.global_transform.affine_inverse() * mi.global_transform
        var old_parent := mi.get_parent()
        if old_parent != null:
            old_parent.remove_child(mi)
        pivot.add_child(mi)
        mi.transform = pivot.transform.affine_inverse() * old_local
    _limb_pivots.append({"pivot": pivot, "side": side, "kind": kind})


func _remove_procedural_pivots_of_kind(model_root: Node3D, kind: String) -> void:
    for i in range(_limb_pivots.size() - 1, -1, -1):
        if str(_limb_pivots[i].get("kind", "")) == kind:
            var pivot := _limb_pivots[i].get("pivot") as Node3D
            if pivot != null and is_instance_valid(pivot):
                # Restore original mesh placement before removing an incomplete
                # one-sided pivot, so no character part is accidentally deleted.
                for child in pivot.get_children().duplicate():
                    var saved_global := (child as Node3D).global_transform if child is Node3D else Transform3D.IDENTITY
                    pivot.remove_child(child)
                    model_root.add_child(child)
                    if child is Node3D:
                        (child as Node3D).global_transform = saved_global
                pivot.free()
            _limb_pivots.remove_at(i)


func _update_carried_prop() -> void:
    if _carried_prop != null:
        _carried_prop.queue_free()
        _carried_prop = null
    if _carry_anchor == null:
        return
    var prop_path := ""
    var prop_scale := 0.55
    if anim_state == AnimState.CARRY_BASKET:
        prop_path = "res://assets/models/props/extra/customer_order_basket.glb"
        prop_scale = 0.60
    elif anim_state == AnimState.CARRY_CUP:
        prop_path = "res://assets/models/props/extra/takeaway_coffee_cup.glb"
        prop_scale = 0.65
    if prop_path.is_empty() or not ResourceLoader.exists(prop_path):
        return
    var packed := load(prop_path) as PackedScene
    if packed == null:
        return
    var inst := packed.instantiate() as Node3D
    if inst != null:
        _carry_anchor.add_child(inst)
        inst.scale = Vector3.ONE * prop_scale
        _carried_prop = inst

func _ensure_helper_nodes() -> void:
    if _carry_anchor == null and model_pivot != null:
        _carry_anchor = Node3D.new()
        _carry_anchor.name = "CarryAnchor"
        _carry_anchor.position = Vector3(0.0, 0.78, 0.44)
        model_pivot.add_child(_carry_anchor)

    if _reaction_root == null:
        _reaction_root = Node3D.new()
        _reaction_root.name = "ReactionBubble"
        _reaction_root.visible = false
        add_child(_reaction_root)

        _reaction_icon = Sprite3D.new()
        _reaction_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        _reaction_icon.no_depth_test = true
        _reaction_icon.pixel_size = 0.0022
        _reaction_icon.position = Vector3(0.0, 0.28, 0.0)
        _reaction_root.add_child(_reaction_icon)

        _reaction_label = Label3D.new()
        _reaction_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        _reaction_label.no_depth_test = true
        _reaction_label.font_size = 32
        _reaction_label.outline_size = 9
        _reaction_label.modulate = Color("#2e5f58")
        _reaction_label.outline_modulate = Color("#fff9ee")
        _reaction_label.position = Vector3(0.0, 0.0, 0.0)
        _reaction_root.add_child(_reaction_label)

func _load_character_model() -> void:
    # Remove the previous visual model synchronously. queue_free() left the old
    # mesh visible until the end of the frame when CustomerActor.apply_profile()
    # replaced the default Customer.tscn model, briefly producing two overlapping faces.
    for child in model_pivot.get_children():
        if child != _carry_anchor:
            model_pivot.remove_child(child)
            child.free()
    _loaded_model = null
    _anim_player = null
    has_skeletal_rig = false
    active_clip_name = ""
    _limb_pivots.clear()

    if model_path.is_empty() or not ResourceLoader.exists(model_path):
        return

    var packed := load(model_path) as PackedScene
    if packed == null:
        push_warning("CharacterActor: could not load PackedScene: " + model_path)
        return

    var inst := packed.instantiate() as Node3D
    if inst == null:
        return

    # Normalize the character asset's local forward axis to the controller's +Z.
    # The supplied human chibi models have their single face on local -Z.
    inst.rotation.y = deg_to_rad(model_forward_yaw_degrees)
    model_pivot.add_child(inst)
    _loaded_model = inst
    _ensure_valid_mesh_normals(inst)
    has_skeletal_rig = _contains_skeleton(inst)
    _anim_player = _find_animation_player(inst)
    if not has_skeletal_rig:
        _setup_procedural_limb_pivots(inst)

    if outfit_material != null:
        _apply_outfit_material(inst, outfit_material)
    elif outfit_tint != Color.WHITE:
        _apply_tint(inst, outfit_tint)

    # Normalize scale so world height matches target_height and feet touch Y=0.
    var raw_aabb := _compute_local_aabb(inst)
    if raw_aabb.size.y > 0.001:
        var scale_factor := target_height / raw_aabb.size.y
        inst.scale = Vector3.ONE * scale_factor
        inst.position.y = -raw_aabb.position.y * scale_factor
    _base_pivot_y = 0.0
    model_pivot.position.y = _base_pivot_y
    model_pivot.rotation = Vector3.ZERO

static var _repaired_mesh_cache: Dictionary = {}

func _ensure_valid_mesh_normals(model_root: Node3D) -> void:
    # The supplied human chibi GLBs were exported without vertex normals.
    # In gl_compatibility, missing normals fall back to a constant local +Z normal,
    # which after the 180-degree forward yaw points away from the front key light
    # and makes character faces look dark while their backs look bright.
    for mi in _find_mesh_instances(model_root):
        if mi.mesh == null:
            continue
        var orig_mesh := mi.mesh
        var needs_normals := false
        for s in range(orig_mesh.get_surface_count()):
            var arr := orig_mesh.surface_get_arrays(s)
            if arr.size() <= Mesh.ARRAY_NORMAL or arr[Mesh.ARRAY_NORMAL] == null:
                needs_normals = true
                break

        if needs_normals:
            var cache_key := "%s::%s" % [model_path, mi.name]
            if _repaired_mesh_cache.has(cache_key):
                mi.mesh = _repaired_mesh_cache[cache_key] as ArrayMesh
            else:
                var fixed_mesh := ArrayMesh.new()
                for s in range(orig_mesh.get_surface_count()):
                    var mat := orig_mesh.surface_get_material(s)
                    var st := SurfaceTool.new()
                    st.create_from(orig_mesh, s)
                    st.generate_normals(false)
                    var temp_mesh := st.commit()
                    # Verify normals point outward from mesh center; flip if inverted.
                    var out_dot := _average_outward_normal_dot(temp_mesh, 0)
                    if out_dot < 0.0:
                        st.clear()
                        st.create_from(orig_mesh, s)
                        st.generate_normals(true)
                    st.commit(fixed_mesh)
                    if mat != null:
                        fixed_mesh.surface_set_material(fixed_mesh.get_surface_count() - 1, mat)
                _repaired_mesh_cache[cache_key] = fixed_mesh
                mi.mesh = fixed_mesh

        # Prevent small upper-head meshes (bangs/brows/eyes) from self-shadowing the face.
        var aabb := mi.get_aabb()
        if aabb.get_center().y > 1.20 and aabb.size.length() < 0.55:
            mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _average_outward_normal_dot(mesh: Mesh, surface_idx: int) -> float:
    if mesh == null or surface_idx >= mesh.get_surface_count():
        return 1.0
    var arr := mesh.surface_get_arrays(surface_idx)
    if arr.size() <= Mesh.ARRAY_NORMAL or arr[Mesh.ARRAY_VERTEX] == null or arr[Mesh.ARRAY_NORMAL] == null:
        return 1.0
    var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
    var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
    if verts.is_empty() or norms.size() != verts.size():
        return 1.0
    var center := mesh.get_aabb().get_center()
    var sum := 0.0
    for i in range(verts.size()):
        var dir := verts[i] - center
        if dir.length_squared() > 0.00001:
            sum += dir.normalized().dot(norms[i])
    return sum / float(verts.size())

func _apply_outfit_material(node: Node, mat: Material) -> void:
    for mi in _find_mesh_instances(node):
        if mi.mesh == null:
            continue
        for s in range(mi.mesh.get_surface_count()):
            var orig := mi.mesh.surface_get_material(s)
            if orig != null and orig.resource_name == "Joint_Graphite":
                continue
            mi.set_surface_override_material(s, mat)

func _apply_tint(node: Node, tint: Color) -> void:
    for mi in _find_mesh_instances(node):
        if mi.mesh == null:
            continue
        for s in range(mi.mesh.get_surface_count()):
            var mat := mi.get_active_material(s)
            if mat != null and mat.resource_name == "Joint_Graphite":
                continue
            if mat is StandardMaterial3D:
                var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
                dup.albedo_color = dup.albedo_color * tint
                mi.set_surface_override_material(s, dup)

func _configure_label() -> void:
    if name_label == null:
        return
    name_label.visible = show_name_label and not display_name.is_empty()
    name_label.text = display_name
    name_label.position = Vector3(0.0, target_height + 0.26, 0.0)

func _configure_collision() -> void:
    if collision_shape == null:
        return
    var capsule := collision_shape.shape as CapsuleShape3D
    if capsule == null:
        capsule = CapsuleShape3D.new()
        collision_shape.shape = capsule
    capsule.radius = 0.32
    capsule.height = target_height
    collision_shape.position = Vector3(0.0, target_height * 0.5, 0.0)

func _contains_skeleton(node: Node) -> bool:
    if node is Skeleton3D:
        return true
    for c in node.get_children():
        if _contains_skeleton(c):
            return true
    return false

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for c in node.get_children():
        var found := _find_animation_player(c)
        if found != null:
            return found
    return null

func _compute_local_aabb(root_node: Node3D) -> AABB:
    var result := AABB()
    var has_any := false
    var root_inv := root_node.global_transform.affine_inverse()
    for mi in _find_mesh_instances(root_node):
        var rel_xform := root_inv * mi.global_transform
        var transformed := rel_xform * mi.get_aabb()
        if not has_any:
            result = transformed
            has_any = true
        else:
            result = result.merge(transformed)
    return result

func _find_mesh_instances(node: Node) -> Array[MeshInstance3D]:
    var out: Array[MeshInstance3D] = []
    if node is MeshInstance3D:
        out.append(node)
    for child in node.get_children():
        out.append_array(_find_mesh_instances(child))
    return out
