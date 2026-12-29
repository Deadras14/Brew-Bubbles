class_name FeedbackManager
extends Node

## Centralized presentation-only VFX & Reward Feedback coordinator (Phase 5).
## Listens to authoritative OrderManager & DayController signals; NEVER modifies coins or order state.
## Respects SettingsManager.reduced_motion and reduced_particles, and cleans up safely on pause/cancel.

const COIN_ICON_PATH := "res://assets/ui/icons/coin.png"

# World positions matching the 3D shop interior stations.
const STATION_WORLD_POS: Dictionary = {
	"washer_0": Vector3(-3.00, 0.72, -3.18),
	"washer_1": Vector3(-1.70, 0.72, -3.18),
	"washer_2": Vector3(-0.20, 0.72, -3.18),
	"washer_3": Vector3(1.10, 0.72, -3.18),
	"dryer_0": Vector3(2.35, 0.95, -3.18),
	"dryer_1": Vector3(3.35, 0.95, -3.18),
	"folding_0": Vector3(0.0, 1.18, 0.10),
	"folding_1": Vector3(4.35, 1.18, 2.55),
	"ironing_board": Vector3(6.20, 0.96, 0.15),
	"espresso_0": Vector3(-4.85, 1.85, 2.52),
}

var _world_vfx_root: Node3D = null
var _hud_vfx_root: Control = null
var _order_manager: OrderManager = null
var _active_station_emitters: Dictionary = {} # station_id -> CPUParticles3D
var _active_station_rigs: Dictionary = {} # station_id -> Dictionary {root, rotor, glow_mat, kind, ready}
var _station_props: Dictionary = {} # station_id -> Dictionary {node, base_pos, base_scale}
var _station_progress_bars: Dictionary = {} # station_id -> Dictionary {root, fill, fill_mat, label}
var _order_to_station: Dictionary = {} # order_id -> station_id
var _ironing_fx_timer: float = 0.0
var _ironing_fx_node: Node3D = null
var _vfx_clock: float = 0.0
var _played_coin_tx_ids: Dictionary = {} # order_id -> true (deduplication)
var _played_combo_ids: Dictionary = {} # key -> true (deduplication)
var _combo_banner: PanelContainer = null
var _combo_label: Label = null
var _combo_timer: float = 0.0
var _paused: bool = false

func setup(world_parent: Node3D, hud_parent: Control, order_mgr: OrderManager) -> void:
	_world_vfx_root = Node3D.new()
	_world_vfx_root.name = "StationVFXRoot"
	world_parent.add_child(_world_vfx_root)

	_hud_vfx_root = Control.new()
	_hud_vfx_root.name = "RewardVFXLayer"
	_hud_vfx_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_vfx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_parent.add_child(_hud_vfx_root)

	_build_combo_banner()

	_order_manager = order_mgr
	_order_manager.order_created.connect(_on_order_created)
	_order_manager.order_updated.connect(_on_order_updated)
	_order_manager.order_served.connect(_on_order_served)
	_order_manager.order_cancelled.connect(_on_order_cancelled)
	_order_manager.combo_bonus_awarded.connect(_on_combo_awarded)
	_order_manager.audio_hook.connect(_on_audio_hook)

	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_signal("settings_changed"):
		sm.settings_changed.connect(_refresh_emitter_budgets)

func register_station_prop(station_id: String, prop_node: Node3D) -> void:
	if station_id.is_empty() or prop_node == null or not is_instance_valid(prop_node):
		return
	_station_props[station_id] = {
		"node": prop_node,
		"base_pos": prop_node.position,
		"base_scale": prop_node.scale,
	}

func trigger_ironing_effect(duration: float = 2.0) -> void:
	if _world_vfx_root == null:
		return
	_ironing_fx_timer = maxf(_ironing_fx_timer, duration)
	_ensure_station_emitter("ironing_board", "iron_steam")
	if _ironing_fx_node == null or not is_instance_valid(_ironing_fx_node):
		_ironing_fx_node = _build_ironing_fx_rig()
		_world_vfx_root.add_child(_ironing_fx_node)
	_ironing_fx_node.visible = true

func set_paused(paused: bool) -> void:
	_paused = paused
	for sid in _active_station_emitters:
		var p: CPUParticles3D = _active_station_emitters[sid]
		if is_instance_valid(p):
			p.emitting = not paused

func get_active_emitter_count() -> int:
	var n := 0
	for sid in _active_station_emitters:
		var p: CPUParticles3D = _active_station_emitters[sid]
		if is_instance_valid(p) and p.emitting:
			n += 1
	return n

func clear_all_vfx() -> void:
	for sid in _active_station_emitters.keys():
		_stop_station_emitter(sid)
	for sid in _active_station_rigs.keys():
		_stop_station_rig(sid)
	for sid in _station_progress_bars.keys():
		_remove_station_progress_bar(sid)
	_restore_all_station_props()
	_ironing_fx_timer = 0.0
	if _ironing_fx_node != null and is_instance_valid(_ironing_fx_node):
		_ironing_fx_node.queue_free()
		_ironing_fx_node = null
	_order_to_station.clear()
	_played_coin_tx_ids.clear()
	_played_combo_ids.clear()
	if _combo_banner != null:
		_combo_banner.visible = false

func _process(delta: float) -> void:
	if _paused:
		return
	_vfx_clock += delta
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0 and _combo_banner != null:
			_combo_banner.visible = false
	_sync_station_progress_bars()
	_animate_station_rigs_and_props(delta)
	_animate_ironing_effect(delta)

func _sync_station_progress_bars() -> void:
	if _order_manager == null or _hud_vfx_root == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var active_sids: Dictionary = {}
	for order in _order_manager.active_orders:
		if order == null or order.is_terminal():
			continue
		var sid := order.assigned_station_id
		if sid.is_empty() or not STATION_WORLD_POS.has(sid):
			continue
		active_sids[sid] = true
		var bar_info := _get_or_create_station_progress_bar(sid)
		var card: PanelContainer = bar_info["card"]
		var bar: ProgressBar = bar_info["bar"]
		var fill_style: StyleBoxFlat = bar_info["fill_style"]
		var lbl: Label = bar_info["label"]

		# Project 3D station position cleanly into crisp 2D HUD space!
		var world_anchor: Vector3 = STATION_WORLD_POS[sid] + Vector3(0.0, 1.15, 0.0)
		var screen_pt := cam.unproject_position(world_anchor)
		var local_pt := _hud_vfx_root.get_global_transform_with_canvas().affine_inverse() * screen_pt
		card.position = local_pt - Vector2(card.size.x * 0.5, card.size.y * 0.5)

		var ratio := clampf(order.get_progress_ratio(), 0.0, 1.0)
		bar.value = ratio * 100.0

		var step_word := "Working"
		var bar_col := Color("#4aa88c")
		if order.service_type == OrderData.ServiceType.LAUNDRY:
			match order.laundry_step:
				OrderData.LaundryStep.WASH:
					step_word = "Washing"
					bar_col = Color("#4da9c4")
				OrderData.LaundryStep.DRY:
					step_word = "Drying"
					bar_col = Color("#e39b4b")
				OrderData.LaundryStep.FOLD:
					step_word = "Folding"
					bar_col = Color("#63ad8b")
		else:
			step_word = "Brewing"
			bar_col = Color("#a86d48")

		if order.step_timer_finished:
			fill_style.bg_color = Color("#3ca374")
			lbl.text = "✓ %s READY!" % step_word
			lbl.add_theme_color_override("font_color", Color("#216b52"))
		else:
			fill_style.bg_color = bar_col
			lbl.text = "%s • %ds (%d%%)" % [step_word, int(ceilf(order.step_remaining_time)), int(roundf(ratio * 100.0))]
			lbl.add_theme_color_override("font_color", Color("#3a322a"))

	for existing_sid in _station_progress_bars.keys():
		if not active_sids.has(existing_sid):
			_remove_station_progress_bar(existing_sid)

func _get_or_create_station_progress_bar(station_id: String) -> Dictionary:
	if _station_progress_bars.has(station_id):
		return _station_progress_bars[station_id]
	var card := PanelContainer.new()
	card.name = "LoadCard_" + station_id
	card.custom_minimum_size = Vector2(142.0, 46.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1.0, 0.976, 0.918, 0.96)
	st.border_color = Color("#b89b72")
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.shadow_color = Color(0.15, 0.22, 0.19, 0.22)
	st.shadow_size = 4
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 4
	st.content_margin_bottom = 5
	card.add_theme_stylebox_override("panel", st)
	_hud_vfx_root.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vbox)

	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("#3a322a"))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(124.0, 11.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color("#e3dac7")
	bg_style.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg_style)

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color("#4da9c4")
	fill_style.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("fill", fill_style)
	vbox.add_child(bar)

	var info := {"card": card, "bar": bar, "fill_style": fill_style, "label": lbl}
	_station_progress_bars[station_id] = info
	return info

func _remove_station_progress_bar(station_id: String) -> void:
	if not _station_progress_bars.has(station_id):
		return
	var info: Dictionary = _station_progress_bars[station_id]
	var c: Control = info.get("card", null)
	if is_instance_valid(c):
		c.queue_free()
	_station_progress_bars.erase(station_id)

func _on_audio_hook(event_name: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_event(event_name)

func _on_order_created(_order: OrderData) -> void:
	_on_audio_hook("order_created")

func _on_order_updated(order: OrderData) -> void:
	if _paused or order == null:
		return
	var prev_sid: String = str(_order_to_station.get(order.order_id, ""))
	if order.is_terminal():
		_stop_order_emitter(order)
		return

	var sid := order.assigned_station_id
	if not prev_sid.is_empty() and prev_sid != sid:
		_stop_station_emitter(prev_sid)
		_stop_station_rig(prev_sid)
		_order_to_station.erase(order.order_id)

	if sid.is_empty():
		if not prev_sid.is_empty():
			_spawn_completion_sparkle(prev_sid)
			HapticsManager.task_complete(get_tree())
		return

	if order.state == OrderData.OrderState.IN_PROGRESS and not order.step_timer_finished:
		if order.service_type == OrderData.ServiceType.LAUNDRY:
			if order.laundry_step == OrderData.LaundryStep.WASH:
				_ensure_station_emitter(sid, "bubbles")
				_ensure_station_rig(sid, "wash", false)
				_order_to_station[order.order_id] = sid
			elif order.laundry_step == OrderData.LaundryStep.DRY:
				_ensure_station_emitter(sid, "warm_air")
				_ensure_station_rig(sid, "dry", false)
				_order_to_station[order.order_id] = sid
			elif order.laundry_step == OrderData.LaundryStep.FOLD:
				_stop_station_emitter(prev_sid)
				_stop_station_rig(prev_sid)
				_ensure_station_emitter(sid, "fresh_sparkle")
				_ensure_station_rig(sid, "fold", false)
				_order_to_station[order.order_id] = sid
			else:
				_stop_order_emitter(order)
		else:
			if order.coffee_step == OrderData.CoffeeStep.BREW:
				var kind := "cool_sparkle" if order.catalog_id == "iced_coffee" else "steam"
				_ensure_station_emitter(sid, kind)
				_order_to_station[order.order_id] = sid
	else:
		if _active_station_emitters.has(sid):
			_stop_station_emitter(sid)
			if _active_station_rigs.has(sid):
				_ensure_station_rig(sid, str(_active_station_rigs[sid].get("kind", "wash")), true)
			_spawn_completion_sparkle(sid)
			HapticsManager.task_complete(get_tree())

func _on_order_served(order: OrderData, reward: int) -> void:
	if order == null:
		return
	_stop_order_emitter(order)
	if _played_coin_tx_ids.has(order.order_id):
		return # Deduplicated: at most one coin flight per committed transaction.
	_played_coin_tx_ids[order.order_id] = true
	spawn_coin_fly_effect(reward)
	HapticsManager.task_complete(get_tree())

func _on_order_cancelled(order: OrderData, _reason: String) -> void:
	if order == null:
		return
	_stop_order_emitter(order)

func _stop_order_emitter(order: OrderData) -> void:
	var sid: String = str(_order_to_station.get(order.order_id, order.assigned_station_id))
	_order_to_station.erase(order.order_id)
	_stop_station_emitter(sid)
	_stop_station_rig(sid)

func _on_combo_awarded(customer_name: String, bonus_amount: int) -> void:
	var key := "%s_%d_%d" % [customer_name, bonus_amount, _played_combo_ids.size()]
	_played_combo_ids[key] = true
	show_combo_celebration(customer_name, bonus_amount)
	HapticsManager.combo_celebration(get_tree())

# ---------------- 3D STATION PARTICLES (MOBILE BUDGETED) ----------------

func _ensure_station_emitter(station_id: String, effect_kind: String) -> void:
	if _world_vfx_root == null or not STATION_WORLD_POS.has(station_id):
		return
	if _active_station_emitters.has(station_id):
		var existing: CPUParticles3D = _active_station_emitters[station_id]
		if is_instance_valid(existing):
			existing.emitting = true
			return

	var sm := get_node_or_null("/root/SettingsManager")
	var reduced := (sm != null and bool(sm.reduced_particles))

	var particles := CPUParticles3D.new()
	particles.name = "VFX_" + station_id
	particles.position = STATION_WORLD_POS[station_id]
	particles.amount = 6 if reduced else 16
	particles.lifetime = 1.05 if effect_kind == "bubbles" or effect_kind == "iron_steam" else 0.90
	particles.local_coords = true
	particles.direction = Vector3(0.0, 1.0, 0.22)
	particles.spread = 38.0 if effect_kind == "iron_steam" or effect_kind == "bubbles" else 28.0
	particles.gravity = Vector3(0.0, 0.35 if effect_kind == "bubbles" or effect_kind == "iron_steam" else 0.22, 0.0)
	particles.initial_velocity_min = 0.42
	particles.initial_velocity_max = 0.95 if effect_kind == "iron_steam" else 0.82
	particles.scale_amount_min = 0.65
	particles.scale_amount_max = 1.35

	var sphere := SphereMesh.new()
	sphere.radius = 0.072 if effect_kind == "bubbles" or effect_kind == "iron_steam" else 0.052
	sphere.height = sphere.radius * 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.22 if effect_kind == "bubbles" else 0.40
	match effect_kind:
		"bubbles":
			mat.albedo_color = Color(0.76, 0.95, 1.0, 0.72)
			mat.emission_enabled = true
			mat.emission = Color(0.55, 0.88, 0.98)
			mat.emission_energy_multiplier = 0.35
		"warm_air":
			mat.albedo_color = Color(1.0, 0.87, 0.66, 0.56)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.75, 0.42)
			mat.emission_energy_multiplier = 0.35
		"iron_steam":
			mat.albedo_color = Color(0.98, 0.99, 1.0, 0.68)
			mat.emission_enabled = true
			mat.emission = Color(0.92, 0.97, 1.0)
			mat.emission_energy_multiplier = 0.28
		"fresh_sparkle":
			mat.albedo_color = Color(0.72, 0.98, 0.86, 0.78)
			mat.emission_enabled = true
			mat.emission = Color(0.58, 0.95, 0.78)
			mat.emission_energy_multiplier = 0.55
		"steam":
			mat.albedo_color = Color(1.0, 0.99, 0.96, 0.55)
		"cool_sparkle":
			mat.albedo_color = Color(0.75, 0.92, 1.0, 0.68)
			mat.emission_enabled = true
			mat.emission = Color(0.62, 0.88, 1.0)
			mat.emission_energy_multiplier = 0.40
	sphere.material = mat
	particles.mesh = sphere
	particles.emitting = not _paused
	_world_vfx_root.add_child(particles)
	_active_station_emitters[station_id] = particles

# ---------------- 3D SPINNING DRUMS, MACHINE SHAKE & IRONING RIGS ----------------

func _ensure_station_rig(station_id: String, kind: String, is_ready: bool) -> void:
	if _world_vfx_root == null or not STATION_WORLD_POS.has(station_id):
		return
	if _active_station_rigs.has(station_id):
		var existing: Dictionary = _active_station_rigs[station_id]
		existing["kind"] = kind
		existing["ready"] = is_ready
		var existing_glow_mat: StandardMaterial3D = existing.get("glow_mat") as StandardMaterial3D
		if existing_glow_mat != null:
			if is_ready:
				existing_glow_mat.albedo_color = Color(0.32, 0.88, 0.62, 0.88)
				existing_glow_mat.emission = Color(0.28, 0.92, 0.58)
			elif kind == "wash":
				existing_glow_mat.albedo_color = Color(0.38, 0.82, 0.96, 0.82)
				existing_glow_mat.emission = Color(0.30, 0.78, 0.96)
			elif kind == "dry":
				existing_glow_mat.albedo_color = Color(0.98, 0.72, 0.36, 0.84)
				existing_glow_mat.emission = Color(0.98, 0.64, 0.28)
			else:
				existing_glow_mat.albedo_color = Color(0.54, 0.90, 0.76, 0.80)
				existing_glow_mat.emission = Color(0.45, 0.88, 0.70)
		return

	var rig_root := Node3D.new()
	rig_root.name = "MachineRig_" + station_id
	rig_root.position = STATION_WORLD_POS[station_id]
	_world_vfx_root.add_child(rig_root)

	var glow_mat := StandardMaterial3D.new()
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.emission_enabled = true
	glow_mat.emission_energy_multiplier = 0.65
	glow_mat.roughness = 0.25

	var rotor := Node3D.new()
	rotor.name = "DrumRotor"
	rig_root.add_child(rotor)

	if kind == "wash" or kind == "dry":
		# Glowing porthole ring on the front face of the washer/dryer.
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.21
		torus.outer_radius = 0.27
		ring.mesh = torus
		ring.rotation.x = PI * 0.5
		ring.material_override = glow_mat
		rig_root.add_child(ring)

		# Tumbling pastel clothes blobs inside the spinning drum!
		var cloth_colors: Array[Color] = [
			Color("#df8375"), Color("#e7b458"), Color("#78b39d"), Color("#99c7db")
		]
		for i in range(4):
			var angle := float(i) * (TAU / 4.0)
			var blob := MeshInstance3D.new()
			var smesh := SphereMesh.new()
			smesh.radius = 0.085
			smesh.height = 0.14
			blob.mesh = smesh
			blob.position = Vector3(cos(angle) * 0.11, sin(angle) * 0.11, 0.02)
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = cloth_colors[i % cloth_colors.size()]
			cmat.roughness = 0.72
			blob.material_override = cmat
			rotor.add_child(blob)
	else:
		# Folded pastel linen stack pulsing gently on the folding table!
		var stack_colors: Array[Color] = [Color("#f2a094"), Color("#86c2ac"), Color("#f2cf7e")]
		for i in range(3):
			var layer := MeshInstance3D.new()
			var bmesh := BoxMesh.new()
			bmesh.size = Vector3(0.46 - float(i) * 0.04, 0.075, 0.34 - float(i) * 0.03)
			layer.mesh = bmesh
			layer.position = Vector3(0.0, float(i) * 0.078, 0.0)
			var lmat := StandardMaterial3D.new()
			lmat.albedo_color = stack_colors[i]
			lmat.roughness = 0.78
			layer.material_override = lmat
			rotor.add_child(layer)

	_active_station_rigs[station_id] = {
		"root": rig_root,
		"rotor": rotor,
		"glow_mat": glow_mat,
		"kind": kind,
		"ready": is_ready,
	}
	_ensure_station_rig(station_id, kind, is_ready)

func _stop_station_rig(station_id: String) -> void:
	if station_id.is_empty():
		return
	if _active_station_rigs.has(station_id):
		var info: Dictionary = _active_station_rigs[station_id]
		var root_node: Node3D = info.get("root") as Node3D
		if root_node != null and is_instance_valid(root_node):
			root_node.queue_free()
		_active_station_rigs.erase(station_id)
	_restore_station_prop(station_id)

func _animate_station_rigs_and_props(delta: float) -> void:
	var reduced := UIMotion.is_reduced_motion(self)
	var shook_nodes: Dictionary = {}

	for sid in _active_station_rigs.keys():
		var info: Dictionary = _active_station_rigs[sid]
		var rotor: Node3D = info.get("rotor") as Node3D
		var glow_mat: StandardMaterial3D = info.get("glow_mat") as StandardMaterial3D
		var kind: String = str(info.get("kind", "wash"))
		var is_ready: bool = bool(info.get("ready", false))

		if rotor != null and is_instance_valid(rotor):
			if is_ready:
				# Cheerful ready pulse!
				var pulse := 1.0 + sin(_vfx_clock * 6.5) * 0.08
				rotor.scale = Vector3.ONE * pulse
			elif kind == "wash":
				rotor.rotation.z -= delta * 11.5
				rotor.scale = Vector3.ONE
			elif kind == "dry":
				rotor.rotation.z -= delta * 7.2
				rotor.scale = Vector3.ONE
			elif kind == "fold":
				rotor.position.y = absf(sin(_vfx_clock * 5.2)) * 0.05
				rotor.rotation.y = sin(_vfx_clock * 3.4) * 0.14

		if glow_mat != null:
			glow_mat.emission_energy_multiplier = (0.55 + absf(sin(_vfx_clock * 5.5)) * 0.55) if is_ready else 0.55

		# Vibrate the actual 3D washer/dryer prop during active wash/dry cycles!
		if not reduced and not is_ready and (kind == "wash" or kind == "dry") and _station_props.has(sid):
			var pinfo: Dictionary = _station_props[sid]
			var prop_node: Node3D = pinfo.get("node") as Node3D
			if prop_node != null and is_instance_valid(prop_node):
				var pid := prop_node.get_instance_id()
				if not shook_nodes.has(pid):
					shook_nodes[pid] = true
					var base_pos: Vector3 = pinfo["base_pos"]
					var base_scale: Vector3 = pinfo["base_scale"]
					var freq := 40.0 if kind == "wash" else 26.0
					var amp := 0.013 if kind == "wash" else 0.008
					prop_node.position = base_pos + Vector3(sin(_vfx_clock * freq) * amp, absf(cos(_vfx_clock * freq * 0.5)) * (amp * 0.45), 0.0)
					var squash := 1.0 + sin(_vfx_clock * freq * 0.5) * 0.008
					prop_node.scale = Vector3(base_scale.x * squash, base_scale.y / squash, base_scale.z * squash)

	# Restore any registered props that are no longer shaking.
	for sid in _station_props.keys():
		var pinfo: Dictionary = _station_props[sid]
		var prop_node: Node3D = pinfo.get("node") as Node3D
		if prop_node != null and is_instance_valid(prop_node) and not shook_nodes.has(prop_node.get_instance_id()):
			prop_node.position = prop_node.position.lerp(pinfo["base_pos"], clampf(delta * 14.0, 0.0, 1.0))
			prop_node.scale = prop_node.scale.lerp(pinfo["base_scale"], clampf(delta * 14.0, 0.0, 1.0))

func _restore_station_prop(station_id: String) -> void:
	if not _station_props.has(station_id):
		return
	var pinfo: Dictionary = _station_props[station_id]
	var prop_node: Node3D = pinfo.get("node") as Node3D
	if prop_node != null and is_instance_valid(prop_node):
		prop_node.position = pinfo["base_pos"]
		prop_node.scale = pinfo["base_scale"]

func _restore_all_station_props() -> void:
	for sid in _station_props.keys():
		_restore_station_prop(sid)

func _build_ironing_fx_rig() -> Node3D:
	var rig := Node3D.new()
	rig.name = "IroningPressRig"
	rig.position = STATION_WORLD_POS["ironing_board"]

	# Fresh pressed pastel shirt laid flat on the ironing board.
	var shirt := MeshInstance3D.new()
	var smesh := BoxMesh.new()
	smesh.size = Vector3(0.42, 0.03, 0.62)
	shirt.mesh = smesh
	shirt.position = Vector3(0.0, -0.02, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("#9ad0e0")
	smat.roughness = 0.80
	shirt.material_override = smat
	rig.add_child(shirt)

	# Gliding cozy iron head with warm glowing soleplate.
	var iron := Node3D.new()
	iron.name = "GlidingIron"
	rig.add_child(iron)

	var body := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(0.16, 0.09, 0.24)
	body.mesh = bmesh
	body.position = Vector3(0.0, 0.05, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#df8375")
	bmat.roughness = 0.35
	body.material_override = bmat
	iron.add_child(body)

	var sole := MeshInstance3D.new()
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.17, 0.025, 0.26)
	sole.mesh = pmesh
	sole.position = Vector3(0.0, 0.005, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#ffe7c2")
	pmat.emission_enabled = true
	pmat.emission = Color("#ffcf87")
	pmat.emission_energy_multiplier = 0.55
	sole.material_override = pmat
	iron.add_child(sole)
	return rig

func _animate_ironing_effect(delta: float) -> void:
	if _ironing_fx_timer <= 0.0:
		return
	_ironing_fx_timer -= delta
	if _ironing_fx_node != null and is_instance_valid(_ironing_fx_node):
		var iron := _ironing_fx_node.get_node_or_null("GlidingIron") as Node3D
		if iron != null:
			# Smooth back-and-forth ironing glide across the shirt!
			iron.position = Vector3(
				sin(_vfx_clock * 3.8) * 0.09,
				0.015 + absf(sin(_vfx_clock * 7.6)) * 0.015,
				sin(_vfx_clock * 6.4) * 0.22
			)
			iron.rotation.y = sin(_vfx_clock * 3.8) * 0.18
	if _ironing_fx_timer <= 0.0:
		_stop_station_emitter("ironing_board")
		_spawn_completion_sparkle("ironing_board")
		if _ironing_fx_node != null and is_instance_valid(_ironing_fx_node):
			_ironing_fx_node.visible = false

func _stop_station_emitter(station_id: String) -> void:
	if station_id.is_empty() or not _active_station_emitters.has(station_id):
		return
	var p: CPUParticles3D = _active_station_emitters[station_id]
	_active_station_emitters.erase(station_id)
	if is_instance_valid(p):
		p.emitting = false
		p.queue_free()

func _spawn_completion_sparkle(station_id: String) -> void:
	if _world_vfx_root == null or not STATION_WORLD_POS.has(station_id):
		return
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null and bool(sm.reduced_motion):
		return
	var burst := CPUParticles3D.new()
	burst.position = STATION_WORLD_POS[station_id] + Vector3(0.0, 0.25, 0.0)
	burst.one_shot = true
	burst.explosiveness = 0.85
	burst.amount = 6
	burst.lifetime = 0.45
	burst.spread = 65.0
	burst.direction = Vector3(0.0, 1.0, 0.0)
	burst.initial_velocity_min = 0.8
	burst.initial_velocity_max = 1.4
	var mesh := SphereMesh.new()
	mesh.radius = 0.045
	mesh.height = 0.09
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffe07d")
	mat.emission_enabled = true
	mat.emission = Color("#ffe07d")
	mat.emission_energy_multiplier = 0.6
	mesh.material = mat
	burst.mesh = mesh
	burst.emitting = true
	_world_vfx_root.add_child(burst)
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free()
	)

func _refresh_emitter_budgets() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	var reduced := (sm != null and bool(sm.reduced_particles))
	for sid in _active_station_emitters:
		var p: CPUParticles3D = _active_station_emitters[sid]
		if is_instance_valid(p):
			p.amount = 4 if reduced else 10

# ---------------- 2D HUD REWARD & COMBO EFFECTS ----------------

func spawn_coin_fly_effect(reward_amount: int) -> void:
	if _hud_vfx_root == null or not _hud_vfx_root.is_visible_in_tree():
		return
	var holder := HBoxContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override("separation", 4)
	_hud_vfx_root.add_child(holder)

	var icon := TextureRect.new()
	icon.texture = load(COIN_ICON_PATH) as Texture2D
	icon.custom_minimum_size = Vector2(28.0, 28.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(icon)

	var lbl := Label.new()
	lbl.text = "+%d" % reward_amount
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color("#3a6e59"))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(lbl)

	var vis := _hud_vfx_root.get_rect().size
	var start_pos := Vector2(vis.x * 0.48, vis.y * 0.56)
	var end_pos := Vector2(vis.x - 145.0, 28.0)
	holder.position = start_pos

	if UIMotion.is_reduced_motion(self):
		holder.position = end_pos + Vector2(0.0, 42.0)
		var tw := holder.create_tween()
		tw.tween_property(holder, "modulate:a", 0.0, 0.55)
		tw.tween_callback(holder.queue_free)
	else:
		var tw := holder.create_tween()
		tw.set_parallel(true)
		tw.tween_property(holder, "position", end_pos, 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(holder, "modulate:a", 0.15, 0.58).set_delay(0.25)
		tw.chain().tween_callback(holder.queue_free)

func show_combo_celebration(customer_name: String, bonus_amount: int) -> void:
	if _combo_banner == null:
		return
	_combo_label.text = "★ Laundry + Kape Combo! (%s) +%d S-Coins ★" % [customer_name, bonus_amount]
	_combo_banner.visible = true
	_combo_timer = 1.6
	UIMotion.animate_panel_open(_combo_banner)

func _build_combo_banner() -> void:
	_combo_banner = PanelContainer.new()
	_combo_banner.name = "ComboCelebrationBanner"
	_combo_banner.visible = false
	_combo_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_combo_banner.offset_left = -245.0
	_combo_banner.offset_right = 245.0
	_combo_banner.offset_top = 128.0
	_combo_banner.offset_bottom = 178.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff3d6")
	style.border_color = Color("#d98b6c")
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_combo_banner.add_theme_stylebox_override("panel", style)
	_hud_vfx_root.add_child(_combo_banner)

	_combo_label = Label.new()
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_combo_label.add_theme_font_size_override("font_size", 17)
	_combo_label.add_theme_color_override("font_color", Color("#9a4a38"))
	_combo_banner.add_child(_combo_label)
