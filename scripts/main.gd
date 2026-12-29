extends Node3D

## Sampay & Kape — Phase 4: Core Laundry & Coffee Gameplay, Combined Combo Service,
## Day 1-5 Progression, Day Results, and SaveManager integration.

const SHOP_DIR := "res://assets/models/shop/"
const PROP_DIR := "res://assets/models/props/"
const EXTRA_PROP_DIR := "res://assets/models/props/extra/"
const CAFE_DIR := "res://assets/models/cafe/"
const LAUNDRY_DIR := "res://assets/models/laundry/"
const CHAR_DIR := "res://assets/models/characters/"

const STAFF_SCENE: PackedScene = preload("res://scenes/characters/Staff.tscn")
const PLAYER_HELPER_SCENE: PackedScene = preload("res://scenes/characters/PlayerHelper.tscn")
const CAFE_COUNTER_PROP: PackedScene = preload("res://scenes/props/CafeCounterProp.tscn")
const WASHER_ROW_PROP: PackedScene = preload("res://scenes/props/WasherRowProp.tscn")
const FOLDING_COUNTER_PROP: PackedScene = preload("res://scenes/props/FoldingCounterProp.tscn")
const BISTRO_TABLE_PROP: PackedScene = preload("res://scenes/props/BistroTableSetProp.tscn")
const DROP_OFF_COUNTER_PROP: PackedScene = preload("res://scenes/props/DropOffCounterProp.tscn")

const MAT_WALL_CREAM: Material = preload("res://assets/materials/M_Wall_Cream.tres")
const MAT_WALL_MINT: Material = preload("res://assets/materials/M_Wall_Mint.tres")
const MAT_WOOD_HONEY: Material = preload("res://assets/materials/M_Wood_Honey.tres")
const MAT_WOOD_TRIM: Material = preload("res://assets/materials/M_Wood_Trim.tres")
const MAT_COUNTER_MINT: Material = preload("res://assets/materials/M_Counter_Mint.tres")
const MAT_CORAL_ACCENT: Material = preload("res://assets/materials/M_Coral_Accent.tres")
const MAT_LINEN_CREAM: Material = preload("res://assets/materials/M_Linen_Cream.tres")

@onready var shop_navigation: ShopNavigation = $ShopNavigation
@onready var world: Node3D = $World
@onready var characters_root: Node3D = $Characters
@onready var visit_manager: CustomerVisitManager = $CustomerVisitManager
@onready var order_manager: OrderManager = $OrderManager
@onready var day_controller: DayController = $DayController
@onready var feedback_manager: FeedbackManager = $FeedbackManager
@onready var community_manager: CommunityManager = $CommunityManager
@onready var camera: Camera3D = $Camera3D
@onready var key_light: DirectionalLight3D = $KeyLight
@onready var fill_light: OmniLight3D = $FillLight
@onready var shop_hud: ShopHUD = $ShopHUD
@onready var debug_panel: Phase3DebugPanel = $Phase3DebugPanel

var player_helper: PlayerHelper = null
var staff_actors: Array[StaffActor] = []
var shop_is_open: bool = false
var _last_tap_msec: int = 0
var _app_paused: bool = false
var _order_rng := RandomNumberGenerator.new()
var _optional_decor_nodes: Array[Node3D] = []

func _gs() -> Node:
	return get_node_or_null("/root/GameState")

func _sm() -> Node:
	return get_node_or_null("/root/SaveManager")

func _ready() -> void:
	_order_rng.seed = 202604
	var sm := _sm()
	if sm != null:
		sm.load_game()
	_setup_camera()
	_setup_world_environment()
	_build_shop_shell()
	_build_furniture_and_props()
	_apply_graphics_quality()
	var settings_mgr := get_node_or_null("/root/SettingsManager")
	if settings_mgr != null and settings_mgr.has_signal("settings_changed"):
		settings_mgr.settings_changed.connect(_apply_graphics_quality)
	shop_navigation.build_and_bake()
	_spawn_staff_and_helper()
	visit_manager.setup(characters_root)
	debug_panel.setup(visit_manager, player_helper, shop_navigation)
	_connect_gameplay_systems()
	var gs := _gs()
	day_controller.prepare_day(int(gs.current_day) if gs != null else 1)

func _process(_delta: float) -> void:
	if player_helper == null or shop_hud == null:
		return
	var controls_allowed := not _app_paused and not shop_hud.is_modal_open()
	if shop_hud.virtual_joystick != null:
		shop_hud.virtual_joystick.set_input_enabled(controls_allowed)
	if shop_hud.interact_button != null:
		shop_hud.interact_button.set_input_enabled(controls_allowed)

	if not controls_allowed:
		player_helper.set_manual_move_input(Vector2.ZERO, camera)
		return

	# Combine VirtualJoystick analog vector with unified Input Map PC keys (WASD / Arrow keys).
	var move_vec := shop_hud.virtual_joystick.output_vector if shop_hud.virtual_joystick != null else Vector2.ZERO
	if move_vec.length_squared() < 0.001:
		var kx := 0.0
		var ky := 0.0
		if InputMap.has_action("move_left") and InputMap.has_action("move_right"):
			kx = Input.get_axis("move_left", "move_right")
			ky = Input.get_axis("move_up", "move_down")
		else:
			kx = Input.get_axis("ui_left", "ui_right")
			ky = Input.get_axis("ui_up", "ui_down")
			if Input.is_key_pressed(KEY_A): kx -= 1.0
			if Input.is_key_pressed(KEY_D): kx += 1.0
			if Input.is_key_pressed(KEY_W): ky -= 1.0
			if Input.is_key_pressed(KEY_S): ky += 1.0
		move_vec = Vector2(kx, ky).limit_length(1.0)
	player_helper.set_manual_move_input(move_vec, camera)
	_update_contextual_interact_button()

func _update_contextual_interact_button() -> void:
	if shop_hud.interact_button == null or player_helper == null:
		return
	var best_station: Dictionary = {}
	var best_dist := 2.65
	var ppos := player_helper.global_position
	for st in ShopNavigation.STATIONS:
		var sp: Vector3 = st["stand_pos"]
		var d := Vector2(ppos.x - sp.x, ppos.z - sp.z).length()
		if d <= best_dist:
			best_dist = d
			best_station = st

	if best_station.is_empty():
		shop_hud.interact_button.set_context(false, "Move Closer", "", "")
		return

	var st_id := str(best_station["id"])
	# Check if an active order needs an action at this nearby station.
	var matched_action := _find_order_action_for_station(st_id)
	if not matched_action.is_empty():
		shop_hud.interact_button.set_context(true, str(matched_action["label"]), st_id, str(matched_action["action_id"]))
		return

	# Station is within reach -> show clear contextual station label.
	var default_label := "Interact"
	match st_id:
		"washers_row": default_label = "Use Washer"
		"central_folding": default_label = "Fold"
		"coffee_counter": default_label = "Use Coffee"
		"right_folding": default_label = "Drop Off"
		"ironing_board": default_label = "Iron"
	shop_hud.interact_button.set_context(true, default_label, st_id, "inspect")

func _find_order_action_for_station(station_id: String) -> Dictionary:
	if order_manager == null:
		return {}
	for order in order_manager.active_orders:
		if order == null or order.is_terminal():
			continue
		if order.get_required_station_zone() != station_id:
			continue
		if order.state == OrderData.OrderState.NEW:
			return {"order": order, "action_id": "accept", "label": "Accept Order"}
		if order.state == OrderData.OrderState.READY_FOR_HANDOVER:
			return {"order": order, "action_id": "serve", "label": "Serve / Return"}
		if order.service_type == OrderData.ServiceType.LAUNDRY:
			if order.laundry_step == OrderData.LaundryStep.RECEIVE:
				return {"order": order, "action_id": "wash", "label": "Use Washer"}
			elif order.laundry_step == OrderData.LaundryStep.WASH and order.step_timer_finished:
				return {"order": order, "action_id": "dry", "label": "Use Dryer"}
			elif order.laundry_step == OrderData.LaundryStep.DRY and order.step_timer_finished:
				return {"order": order, "action_id": "fold", "label": "Fold"}
		else:
			if order.coffee_step == OrderData.CoffeeStep.RECEIVE:
				return {"order": order, "action_id": "brew", "label": "Brew Coffee"}
			elif order.coffee_step == OrderData.CoffeeStep.ADD_TOPPING:
				var lbl := "Add Milk" if order.required_topping == "milk" else "Add Ice"
				return {"order": order, "action_id": "topping", "label": lbl, "payload": order.required_topping}
	return {}

func _on_contextual_interact_pressed(station_id: String, _action_id: String) -> void:
	if station_id.is_empty():
		return
	var matched := _find_order_action_for_station(station_id)
	if not matched.is_empty():
		var matched_order: OrderData = matched["order"]
		var payload := str(matched.get("payload", ""))
		_on_station_action_requested(str(matched["action_id"]), matched_order, payload)
		return
	# Calm contextual station acknowledgement when no active order is queued at this station.
	for st in ShopNavigation.STATIONS:
		if str(st["id"]) == station_id:
			player_helper.face_point(st["look_at"], 1.0)
			shop_hud.set_status_message("%s ready — open shop or select an order!" % str(st["label"]))
			break

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_set_app_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_set_app_paused(false)

func _set_app_paused(paused: bool) -> void:
	_app_paused = paused
	if player_helper != null:
		player_helper.set_movement_paused(paused)
	for staff in staff_actors:
		if is_instance_valid(staff):
			staff.set_movement_paused(paused)
	if visit_manager != null:
		visit_manager.set_spawning_paused(paused)
	if order_manager != null:
		order_manager.set_paused(paused)
	if day_controller != null:
		day_controller.set_paused(paused)
	if feedback_manager != null:
		feedback_manager.set_paused(paused)
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.set_paused(paused)

func _unhandled_input(event: InputEvent) -> void:
	# Unified PC Escape/Back modal navigation + Pause/Settings toggle
	if event.is_action_pressed("pause_back") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE):
		if shop_hud != null and shop_hud.close_top_modal():
			get_viewport().set_input_as_handled()
			return
		if shop_hud != null and shop_hud.settings_panel != null:
			shop_hud.settings_panel.open_panel()
			get_viewport().set_input_as_handled()
			return

	if _app_paused or player_helper == null or camera == null:
		return
	if shop_hud != null and shop_hud.is_modal_open():
		return

	# Unified PC E Interact -> calls the EXACT same function as mobile ContextualInteractButton!
	if event.is_action_pressed("interact") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_E):
		if shop_hud.interact_button != null:
			shop_hud.interact_button.trigger_interact()
			get_viewport().set_input_as_handled()
		return
	var screen_pos := Vector2.ZERO
	var triggered := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			screen_pos = mb.position
			triggered = true
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			screen_pos = st.position
			triggered = true

	if not triggered:
		return

	var now_msec := Time.get_ticks_msec()
	if now_msec - _last_tap_msec < 80:
		return
	_last_tap_msec = now_msec

	var ray_origin := camera.project_ray_origin(screen_pos)
	var ray_dir := camera.project_ray_normal(screen_pos)
	var floor_plane := Plane(Vector3.UP, 0.0)
	var hit: Variant = floor_plane.intersects_ray(ray_origin, ray_dir)
	if hit == null:
		return

	var hit_pos: Vector3 = hit
	var station := shop_navigation.find_station_at(hit_pos)
	if not station.is_empty():
		player_helper.command_move_to(hit_pos, station)
	else:
		player_helper.command_move_to(shop_navigation.clamp_to_shop(hit_pos))

func _connect_gameplay_systems() -> void:
	# Authoritative GameState -> HUD bindings
	var gs := _gs()
	var sm := _sm()
	if gs != null:
		gs.coins_changed.connect(func(new_coins: int, _delta: int) -> void:
			shop_hud.set_currency_and_level(int(gs.current_day), new_coins)
		)
		gs.day_changed.connect(func(new_day: int) -> void:
			shop_hud.set_currency_and_level(new_day, int(gs.coins))
		)
		shop_hud.set_currency_and_level(int(gs.current_day), int(gs.coins))
	else:
		shop_hud.set_currency_and_level(1, GameBalance.STARTING_COINS)
	shop_hud.set_goals_progress(0, 3)

	# HUD signals — every visible utility/menu shortcut routes to a live handler.
	shop_hud.open_shop_toggled.connect(_on_open_shop_toggled)
	shop_hud.side_menu_pressed.connect(_on_side_menu_pressed)
	shop_hud.action_shortcut_pressed.connect(_on_action_shortcut_pressed)
	shop_hud.management_action_requested.connect(_on_management_action_requested)
	if shop_hud.interact_button != null:
		shop_hud.interact_button.interact_pressed.connect(_on_contextual_interact_pressed)
	shop_hud.order_board.bind_order_manager(order_manager)
	shop_hud.order_board.order_selected.connect(_on_order_selected)
	shop_hud.station_action_panel.bind_order_manager(order_manager)
	shop_hud.station_action_panel.action_requested.connect(_on_station_action_requested)
	if shop_hud.cashier_checkout_panel != null:
		shop_hud.cashier_checkout_panel.checkout_completed.connect(_on_cashier_checkout_completed)
	shop_hud.day_results_screen.next_day_requested.connect(_on_next_day_requested)
	shop_hud.tutorial_overlay.bind_order_manager(order_manager)
	shop_hud.settings_panel.replay_tutorial_requested.connect(func() -> void:
		var cur_day: int = int(gs.current_day) if gs != null else 1
		var day_cfg := GameBalance.get_day_config(cur_day)
		var tut_key := str(day_cfg.get("tutorial_key", "day1_laundry"))
		if tut_key.is_empty():
			tut_key = "day1_laundry"
		shop_hud.tutorial_overlay.show_tutorial_if_needed(tut_key, true)
	)
	feedback_manager.setup(world, shop_hud.safe_root_control, order_manager)
	if player_helper != null:
		player_helper.station_interaction_started.connect(func(station_id: String) -> void:
			if station_id == "ironing_board" and feedback_manager != null:
				feedback_manager.trigger_ironing_effect(1.8)
		)

	# Phase 6 CommunityManager <-> HUD, Orders & Stories bindings
	if community_manager != null:
		community_manager.load_from_game_state()
		shop_hud.journal_album_screen.bind_community_manager(community_manager)
		shop_hud.daily_goals_panel.bind_community_manager(community_manager)
		shop_hud.set_goals_progress(community_manager.get_goals_completed_count(), 3)
		community_manager.daily_goals_changed.connect(func() -> void:
			shop_hud.set_goals_progress(community_manager.get_goals_completed_count(), 3)
		)
		community_manager.favourite_recognized.connect(func(_cid: String, line: String) -> void:
			shop_hud.set_status_message(line)
		)
		community_manager.story_unlocked.connect(func(_cid: String, story_dict: Dictionary) -> void:
			if not shop_hud.is_modal_open():
				shop_hud.story_dialogue_panel.play_story(story_dict)
		)
		shop_hud.journal_album_screen.replay_story_requested.connect(func(_cid: String, story_dict: Dictionary) -> void:
			shop_hud.story_dialogue_panel.play_story(story_dict)
		)
		shop_hud.story_dialogue_panel.story_finished.connect(func(cid: String, sid: String) -> void:
			community_manager.complete_story(cid, sid)
		)
		if shop_hud.shop_upgrades_panel != null:
			shop_hud.shop_upgrades_panel.upgrade_purchased.connect(func(uid: String, utitle: String) -> void:
				community_manager.on_upgrade_purchased(uid)
				_sync_hired_staff(true)
				shop_hud.set_status_message("★ Upgraded: %s! Check your Goals for bonus S-Coins!" % utitle)
			)
		visit_manager.customer_spawned.connect(func(c: CustomerActor) -> void:
			community_manager.record_customer_visit(c.variant_id)
		)

	# DayController signals
	day_controller.day_started.connect(_on_day_started)
	day_controller.clock_updated.connect(func(day_num: int, time_text: String, _prog: float) -> void:
		shop_hud.set_day_and_time(day_num, time_text)
	)
	day_controller.day_ended.connect(_on_day_ended)

	# CustomerVisitManager <-> OrderManager bindings
	visit_manager.customer_ready_to_order.connect(_on_customer_ready_to_order)
	visit_manager.customer_exited.connect(func(customer: CustomerActor, _happy: bool) -> void:
		order_manager.cancel_orders_for_customer(customer.variant_id, "customer_left")
	)
	order_manager.customer_all_orders_resolved.connect(func(customer_id: String, happy: bool) -> void:
		visit_manager.complete_customer_by_id(customer_id, happy)
	)
	order_manager.combo_bonus_awarded.connect(func(cust_name: String, bonus: int) -> void:
		shop_hud.set_status_message("Laundry + Kape Combo for %s! +%d S-Coins" % [cust_name, bonus])
	)
	order_manager.order_served.connect(func(served_order: OrderData, _rew: int) -> void:
		if community_manager != null:
			community_manager.on_order_served(served_order)
			if not served_order.combo_group_id.is_empty() and order_manager.is_combo_completed(served_order.combo_group_id):
				community_manager.on_combo_completed(served_order.customer_id, served_order.combo_group_id)
		if sm != null:
			sm.save_game()
	)

func _on_side_menu_pressed(section_id: String) -> void:
	match section_id:
		"journal":
			if shop_hud.journal_album_screen != null:
				shop_hud.journal_album_screen.open_album()
		"supplies":
			_show_supplies_panel()
		"staff":
			_show_staff_panel()
		"equipment":
			if shop_hud.shop_upgrades_panel != null:
				shop_hud.shop_upgrades_panel.open_upgrades()
				return
			_show_equipment_panel()
		"boost":
			shop_hud.show_feature_panel(
				"Shop Boosts",
                "No temporary boosts are active in this build. Your café and laundry continue operating normally; no boost purchase or timed bonus is required."
			)
		_:
			shop_hud.show_feature_panel("Shop Information", "This section has no active operation in the current build.")


func _show_supplies_panel() -> void:
	var gs := _gs()
	if gs == null:
		shop_hud.show_feature_panel("Supplies", "Game state is unavailable. Supplies cannot be read or purchased.")
		return
	var body := "Restock supplies used by the service stations. Purchases spend S-Coins and are saved locally.\n\n"
	body += "Detergent: %d\nCoffee beans: %d\nMilk: %d\nIce: %d" % [
		gs.get_supply_count("detergent"),
		gs.get_supply_count("coffee_beans"),
		gs.get_supply_count("milk"),
		gs.get_supply_count("ice")
	]
	var actions: Array[Dictionary] = [
		{"id": "buy_detergent", "label": "Buy detergent +5  ·  8 S-Coins"},
		{"id": "buy_coffee_beans", "label": "Buy coffee beans +10  ·  12 S-Coins"},
		{"id": "buy_milk", "label": "Buy milk +5  ·  6 S-Coins"},
		{"id": "buy_ice", "label": "Buy ice +5  ·  4 S-Coins"}
	]
	shop_hud.show_feature_panel("Supplies & Stock", body, actions)


func _show_staff_panel() -> void:
	var lines := PackedStringArray()
	lines.append("Current people on duty:")
	var staff_count := 0
	if player_helper != null:
		lines.append("• %s — Cashier & Café Owner (You)" % player_helper.display_name)
	if characters_root != null:
		for child in characters_root.get_children():
			if child is StaffActor:
				var staff := child as StaffActor
				lines.append("• %s (%s) — %s" % [staff.display_name, staff.staff_role, staff.get_status_summary()])
				staff_count += 1
	lines.append("")
	lines.append("%d active staff member(s) working with you!" % staff_count)
	lines.append("Kuya Ben handles washers, dryers & folding while you run the Cashier & Café.")
	var actions: Array[Dictionary] = [
		{"id": "open_staff_upgrades", "label": "Hire More Staff & Upgrades"},
	]
	shop_hud.show_feature_panel("Staff on Duty", "\n".join(lines), actions)


func _show_equipment_panel() -> void:
	var lines := PackedStringArray()
	lines.append("Live station availability:")
	for entry in [
		{"kind": "washer", "label": "Washers"},
		{"kind": "dryer", "label": "Dryers"},
		{"kind": "folding", "label": "Folding tables"},
		{"kind": "espresso", "label": "Coffee machines"}
	]:
		var summary: Dictionary = order_manager.get_station_summary(str(entry["kind"]))
		lines.append("%s: %d free / %d total" % [
			str(entry["label"]),
			int(summary.get("free", 0)),
			int(summary.get("total", 0))
		])
	lines.append("")
	lines.append("Availability updates as orders reserve and release machines.")
	shop_hud.show_feature_panel("Equipment Status", "\n".join(lines))


func _on_management_action_requested(action_id: String) -> void:
	var supply_id := ""
	match action_id:
		"buy_detergent":
			supply_id = "detergent"
		"buy_coffee_beans":
			supply_id = "coffee_beans"
		"buy_milk":
			supply_id = "milk"
		"buy_ice":
			supply_id = "ice"
		"open_staff_upgrades":
			shop_hud.hide_coming_soon()
			if shop_hud.shop_upgrades_panel != null:
				shop_hud.shop_upgrades_panel.open_upgrades()
			return
		_:
			shop_hud.set_status_message("That management action is unavailable.")
			return

	var gs := _gs()
	if gs == null:
		shop_hud.set_status_message("Game state unavailable; purchase cancelled.")
		return
	if gs.buy_supply_pack(supply_id):
		var pack: Dictionary = GameState.SUPPLY_PACKS[supply_id]
		shop_hud.set_status_message("%s restocked (+%d)." % [
			str(pack["label"]), int(pack["quantity"])
		])
		var saver := _sm()
		if saver != null:
			saver.save_game()
	else:
		shop_hud.set_status_message("Not enough S-Coins or invalid supply pack.")
	call_deferred("_show_supplies_panel")


func _on_action_shortcut_pressed(action_id: String) -> void:
	if player_helper == null:
		shop_hud.set_status_message("Shop helper is unavailable.")
		return
	var station_id := ""
	match action_id:
		"basket":
			station_id = "right_folding"
		"washer":
			station_id = "washers_row"
		"iron":
			station_id = "ironing_board"
		"towels":
			station_id = "central_folding"
		"parcel":
			station_id = "coffee_counter"
			for order in order_manager.active_orders:
				if order != null and order.state == OrderData.OrderState.READY_FOR_HANDOVER:
					_on_order_selected(order)
					shop_hud.set_status_message("Moving to the Cashier for %s." % order.customer_name)
					return
		_:
			shop_hud.set_status_message("Unknown station shortcut.")
			return

	# Focus an active order that needs this station, otherwise move to the station.
	for order in order_manager.active_orders:
		if order == null or order.is_terminal():
			continue
		if order.get_required_station_zone() == station_id:
			_on_order_selected(order)
			shop_hud.set_status_message("Moving to %s for %s." % [
				station_id.replace("_", " "), order.customer_name
			])
			return

	for st in ShopNavigation.STATIONS:
		if str(st["id"]) == station_id:
			player_helper.command_move_to(st["stand_pos"], st)
			shop_hud.set_status_message("Moving to %s." % str(st["label"]))
			return


func _on_day_started(day_number: int, cfg: Dictionary) -> void:
	shop_is_open = false
	shop_hud.set_shop_open_visual(false)
	order_manager.clear_all_orders()
	visit_manager.clear_all_customers()
	visit_manager.max_active_customers = int(cfg["max_active_customers"])
	visit_manager.min_arrival_interval = float(cfg["arrival_min"])
	visit_manager.max_arrival_interval = float(cfg["arrival_max"])
	shop_hud.set_day_and_time(day_number, "8:00 AM")
	if community_manager != null:
		community_manager.ensure_daily_goals_for_day(day_number)
		shop_hud.set_goals_progress(community_manager.get_goals_completed_count(), 3)
	var gs := _gs()
	shop_hud.set_currency_and_level(day_number, int(gs.coins) if gs != null else GameBalance.STARTING_COINS)
	shop_hud.tutorial_overlay.show_tutorial_if_needed(str(cfg.get("tutorial_key", "")))

func _on_open_shop_toggled(is_open: bool) -> void:
	shop_is_open = is_open
	var gs := _gs()
	var am := get_node_or_null("/root/AudioManager")
	if is_open:
		if gs != null:
			gs.open_shop()
		visit_manager.order_driven_mode = true
		visit_manager.set_shop_open(true)
		day_controller.start_day()
		if am != null:
			am.start_shop_music()
	else:
		if gs != null:
			gs.close_shop()
		visit_manager.set_shop_open(false)
		if am != null:
			am.stop_shop_music()
		if day_controller.day_running:
			day_controller.end_day_now()


func _on_day_ended(summary: Dictionary) -> void:
	shop_is_open = false
	var gs := _gs()
	if gs != null:
		gs.close_shop()
	visit_manager.set_shop_open(false)

	# A day cannot end with customers/orders or station reservations stranded.
	for order in order_manager.active_orders.duplicate():
		order_manager.cancel_order(order, "shop_closed_at_day_end", true)
	summary["cancelled_orders"] = int(gs.day_cancelled_orders) if gs != null else int(summary.get("cancelled_orders", 0))
	visit_manager.clear_all_customers()
	shop_hud.set_shop_open_visual(false)
	feedback_manager.clear_all_vfx()
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.stop_shop_music()
		am.play_event("day_results")
	shop_hud.day_results_screen.show_results(summary)

func _on_next_day_requested() -> void:
	day_controller.start_next_day()

func _on_customer_ready_to_order(customer: CustomerActor) -> void:
	if not order_manager.can_accept_new_order():
		return
	var gs := _gs()
	var cfg := GameBalance.get_day_config(int(gs.current_day) if gs != null else 1)
	var allowed: Array = cfg["allowed_services"]
	var laundry_pool: Array = cfg["laundry_pool"]
	var coffee_pool: Array = cfg["coffee_pool"]
	if allowed.is_empty():
		return

	var pick: String = str(allowed[_order_rng.randi() % allowed.size()])
	var l_id: String = str(laundry_pool[_order_rng.randi() % laundry_pool.size()]) if not laundry_pool.is_empty() else "everyday_clothes"
	var c_id: String = str(coffee_pool[_order_rng.randi() % coffee_pool.size()]) if not coffee_pool.is_empty() else "brewed_coffee"

	if pick == "combo" and not laundry_pool.is_empty() and not coffee_pool.is_empty():
		order_manager.create_combined_orders(customer.variant_id, customer.display_name, l_id, c_id, customer)
	elif pick == "coffee" and not coffee_pool.is_empty():
		order_manager.create_coffee_order(customer.variant_id, customer.display_name, c_id, customer)
	else:
		order_manager.create_laundry_order(customer.variant_id, customer.display_name, l_id, customer)

	# Active accepted services own the customer's wait lifecycle; the generic
	# Phase 3 visit timeout must not make an order customer leave early.
	customer.set_order_driven_mode(order_manager.has_active_orders_for_customer(customer.variant_id))

func _on_order_selected(order: OrderData) -> void:
	shop_hud.station_action_panel.set_selected_order(order)
	if player_helper == null or order == null:
		return
	# If the player clicks an order while an active staff member can take it (e.g., laundry order
	# while you handle the cashier/café, or a second order while you're working), dispatch staff right away!
	for staff in staff_actors:
		if is_instance_valid(staff) and staff.dispatch_to_order(order):
			shop_hud.set_status_message("%s is handling %s (%s)!" % [staff.display_name, order.display_title, order.customer_name])
			if player_helper.helper_state == PlayerHelper.HelperState.WORKING:
				return
			break
	var exact_st := ShopNavigation.get_exact_station_for_order(order, order_manager)
	if not exact_st.is_empty():
		player_helper.command_move_to(exact_st["stand_pos"], exact_st)
		return
	var zone_id := order.get_required_station_zone()
	for st in ShopNavigation.STATIONS:
		if st["id"] == zone_id:
			player_helper.command_move_to(st["center"], st)
			break

func _on_station_action_requested(action_id: String, order: OrderData, payload: String) -> void:
	if order == null or order.is_terminal():
		return
	if player_helper == null:
		shop_hud.set_status_message("Shop helper is unavailable.")
		return
	var gs := _gs()
	if gs == null or not gs.shop_is_open:
		shop_hud.set_status_message("Open the shop before processing services.")
		return

	# Resolve the exact machine/station spot for this order step (e.g., washer_0, dryer_0, folding_0, espresso_0).
	var active_station := ShopNavigation.get_exact_station_for_order(order, order_manager)
	if active_station.is_empty():
		shop_hud.set_status_message("The required station is unavailable. Order not processed.")
		return

	var stand_pos: Vector3 = active_station["stand_pos"]
	var helper_distance := Vector2(
		player_helper.global_position.x - stand_pos.x,
		player_helper.global_position.z - stand_pos.z
	).length()
	if helper_distance > 2.65:
		player_helper.command_move_to(stand_pos, active_station)
		shop_hud.set_status_message("Walk to %s before using it." % str(active_station["label"]))
		return

	# Position and face the exact machine/station being worked on so the character
	# is always standing squarely in front of the active washer, dryer, folding table, or espresso machine.
	var preferred_sid: String = str(active_station.get("id", ""))
	var work_label := "Working..."
	var work_icon := "res://assets/ui/icons/star.png"
	var action_succeeded := false
	match action_id:
		"accept":
			work_label = "Taking Order"
			work_icon = "res://assets/ui/icons/parcel.png"
			action_succeeded = order_manager.accept_order(order)
		"wash":
			work_label = "Loading Washer"
			work_icon = "res://assets/ui/icons/washer.png"
			action_succeeded = order_manager.assign_washer(order, preferred_sid)
		"dry":
			work_label = "Moving to Dryer"
			work_icon = "res://assets/ui/icons/washer.png"
			action_succeeded = order_manager.transfer_to_dryer(order, preferred_sid)
		"fold":
			work_label = "Folding Laundry"
			work_icon = "res://assets/ui/icons/folded_towel.png"
			action_succeeded = order_manager.transfer_to_folding(order, preferred_sid)
		"brew":
			work_label = "Brewing Coffee"
			work_icon = "res://assets/ui/icons/coffee.png"
			action_succeeded = order_manager.start_coffee_brew(order, preferred_sid)
		"topping":
			work_label = "Adding Milk" if payload == "milk" else "Adding Ice"
			work_icon = "res://assets/ui/icons/coffee.png"
			action_succeeded = order_manager.apply_coffee_topping(order, payload)
		"serve":
			# Open the Philippine Peso Cashier Register to receive payment & give change!
			var cashier_spot := ShopNavigation.EXACT_STATION_SPOTS["cashier"]
			player_helper.global_position = Vector3(cashier_spot["stand_pos"].x, 0.0, cashier_spot["stand_pos"].z)
			player_helper.face_point(cashier_spot["look_at"], 1.0)
			if shop_hud.cashier_checkout_panel != null:
				shop_hud.cashier_checkout_panel.open_for_order(order)
				return
			work_label = "Collecting Payment!"
			work_icon = "res://assets/ui/icons/coin.png"
			action_succeeded = order_manager.serve_order(order)

	if action_succeeded:
		var actual_st := ShopNavigation.get_station_spot_by_id(order.assigned_station_id)
		if not actual_st.is_empty():
			active_station = actual_st
		var exact_pos: Vector3 = active_station["stand_pos"]
		player_helper.global_position = Vector3(exact_pos.x, 0.0, exact_pos.z)
		if active_station.has("look_at"):
			player_helper.perform_work_action(active_station["look_at"], work_label, work_icon, 0.95)
	elif active_station.has("look_at"):
		player_helper.perform_work_action(active_station["look_at"], work_label, work_icon, 0.65)

	# Walk helper to the next required machine/station if the next step is at a different station.
	if order.is_active():
		var next_st := ShopNavigation.get_exact_station_for_order(order, order_manager)
		if not next_st.is_empty() and str(next_st.get("id", "")) != str(active_station.get("id", "")):
			player_helper.command_move_to(next_st["stand_pos"], next_st)

func _setup_camera() -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.6
	camera.near = 0.2
	camera.far = 90.0
	camera.position = Vector3(0.0, 12.6, 13.8)
	camera.look_at(Vector3(0.0, 0.70, 0.25), Vector3.UP)
	camera.current = true

func _setup_world_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#b9d2c0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f6ecdc")
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.76
	env.tonemap_white = 2.0
	var world_environment := WorldEnvironment.new()
	world_environment.environment = env
	add_child(world_environment)

func _apply_graphics_quality() -> void:
	var settings_mgr := get_node_or_null("/root/SettingsManager")
	var preset := "Balanced"
	if settings_mgr != null and "graphics_quality" in settings_mgr:
		preset = str(settings_mgr.graphics_quality)
	if key_light != null:
		match preset:
			"Low":
				key_light.shadow_enabled = false
			"High":
				key_light.shadow_enabled = true
				key_light.shadow_blur = 2.6
				key_light.shadow_opacity = 0.30
			_:
				key_light.shadow_enabled = true
				key_light.shadow_blur = 2.2
				key_light.shadow_opacity = 0.28
	var show_extra_decor := (preset != "Low")
	for n in _optional_decor_nodes:
		if is_instance_valid(n):
			n.visible = show_extra_decor

func _get_or_create_zone(zone_name: String) -> Node3D:
	var existing := world.get_node_or_null(zone_name) as Node3D
	if existing != null:
		return existing
	var zone := Node3D.new()
	zone.name = zone_name
	world.add_child(zone)
	return zone

func _build_shop_shell() -> void:
	var floor_zone := _get_or_create_zone("SharedFloor")
	var walls_zone := _get_or_create_zone("OuterWalls")
	var windows_zone := _get_or_create_zone("Windows")
	var entrance_zone := _get_or_create_zone("Entrance")
	var decor_zone := _get_or_create_zone("SharedDecor")

	# Continuous warm honey-oak wood floor shared across both café and laundry zones.
	for gx in [-6.0, -2.0, 2.0, 6.0]:
		for gz in [-2.6, 1.4, 5.4]:
			var tile := _spawn_model(SHOP_DIR + "interior_floor_panel.glb", Vector3(gx, -0.06, gz), 1.0, 0.0, floor_zone, false)
			if tile != null:
				_apply_material_override(tile, MAT_WOOD_HONEY)

	# Subtle horizontal wood-plank accent lines for cozy floor readability (no z-fighting).
	for pz in [-3.4, -2.1, -0.8, 0.5, 1.8, 3.1, 4.4]:
		_add_box(floor_zone, Vector3(0.0, 0.002, pz), Vector3(15.8, 0.003, 0.025), MAT_WOOD_TRIM, false)

	# Outer walls with consistent two-tone mint wainscoting + cream upper wall + warm timber trim.
	for wx in [-6.0, -2.0, 2.0, 6.0]:
		_spawn_model(SHOP_DIR + "mint_wall_panel.glb", Vector3(wx, 0.0, -4.60), 1.0, 0.0, walls_zone, false)
	for wz in [-2.6, 1.4, 5.4]:
		_spawn_model(SHOP_DIR + "mint_wall_panel.glb", Vector3(-8.0, 0.0, wz), 1.0, PI * 0.5, walls_zone, false)
		_spawn_model(SHOP_DIR + "mint_wall_panel.glb", Vector3(8.0, 0.0, wz), 1.0, -PI * 0.5, walls_zone, false)

	# Back wall architectural bands (mint lower, cream upper, honey-wood chair rail & skirting).
	_add_box(walls_zone, Vector3(0.0, 0.58, -4.51), Vector3(15.9, 1.16, 0.04), MAT_WALL_MINT, false)
	_add_box(walls_zone, Vector3(0.0, 1.93, -4.51), Vector3(15.9, 1.54, 0.04), MAT_WALL_CREAM, false)
	_add_box(walls_zone, Vector3(0.0, 1.18, -4.49), Vector3(15.9, 0.07, 0.06), MAT_WOOD_TRIM, false)
	_add_box(walls_zone, Vector3(0.0, 0.06, -4.49), Vector3(15.9, 0.12, 0.06), MAT_WOOD_TRIM, false)

	# Side wall skirting & chair-rail trim for cohesive room framing.
	_add_box(walls_zone, Vector3(-7.92, 0.06, 1.2), Vector3(0.06, 0.12, 11.6), MAT_WOOD_TRIM, false)
	_add_box(walls_zone, Vector3(7.92, 0.06, 1.2), Vector3(0.06, 0.12, 11.6), MAT_WOOD_TRIM, false)
	_add_box(walls_zone, Vector3(-7.92, 1.18, 1.2), Vector3(0.06, 0.07, 11.6), MAT_WOOD_TRIM, false)
	_add_box(walls_zone, Vector3(7.92, 1.18, 1.2), Vector3(0.06, 0.07, 11.6), MAT_WOOD_TRIM, false)

	# Welcoming daylight windows on the back wall (warm timber frames + soft daylight glass).
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color("#e7f4f1")
	glass_mat.emission_enabled = true
	glass_mat.emission = Color("#fff6e3")
	glass_mat.emission_energy_multiplier = 0.25
	glass_mat.roughness = 0.2
	for win_x in [-5.8, 5.8]:
		_add_box(windows_zone, Vector3(win_x, 1.92, -4.48), Vector3(1.85, 0.96, 0.08), MAT_WOOD_TRIM, false)
		_add_box(windows_zone, Vector3(win_x, 1.92, -4.46), Vector3(1.65, 0.78, 0.06), glass_mat, false)
		_add_box(windows_zone, Vector3(win_x, 1.92, -4.44), Vector3(0.05, 0.78, 0.07), MAT_WOOD_TRIM, false)
		_add_box(windows_zone, Vector3(win_x, 1.92, -4.44), Vector3(1.65, 0.05, 0.07), MAT_WOOD_TRIM, false)

	# Shared customer entrance & cozy woven welcome mat.
	_spawn_model(SHOP_DIR + "arched_doorway.glb", Vector3(-7.88, 0.0, 0.65), 1.0, PI * 0.5, entrance_zone, true)
	_add_box(entrance_zone, Vector3(-7.15, 0.008, 0.65), Vector3(0.95, 0.015, 1.45), MAT_CORAL_ACCENT, false)
	_add_box(entrance_zone, Vector3(-7.15, 0.011, 0.65), Vector3(0.76, 0.014, 1.24), MAT_LINEN_CREAM, false)

	# Soft café zone accent rugs under both bistro seating sets & laundry waiting nook.
	_add_box(decor_zone, Vector3(-6.15, 0.007, -1.75), Vector3(2.45, 0.014, 3.85), MAT_COUNTER_MINT, false)
	_add_box(decor_zone, Vector3(-6.15, 0.010, -1.75), Vector3(2.18, 0.012, 3.55), MAT_LINEN_CREAM, false)
	_add_box(decor_zone, Vector3(6.65, 0.007, 2.62), Vector3(1.45, 0.014, 2.15), MAT_CORAL_ACCENT, false)
	_add_box(decor_zone, Vector3(6.65, 0.010, 2.62), Vector3(1.22, 0.012, 1.90), MAT_LINEN_CREAM, false)
	_add_box(decor_zone, Vector3(0.0, 0.006, 0.10), Vector3(3.85, 0.012, 1.95), MAT_WALL_MINT, false)
	_add_box(decor_zone, Vector3(0.0, 0.009, 0.10), Vector3(3.60, 0.010, 1.70), MAT_LINEN_CREAM, false)

	# Wall sign & festive garlands (optional decor hidden in Low graphics quality preset).
	_spawn_model(SHOP_DIR + "shop_wall_sign.glb", Vector3(0.0, 1.48, -4.46), 1.0, 0.0, decor_zone, false)
	var g1 := _spawn_model(SHOP_DIR + "festive_garland.glb", Vector3(-3.35, 1.38, -4.45), 1.0, 0.0, decor_zone, false)
	var g2 := _spawn_model(SHOP_DIR + "festive_garland.glb", Vector3(3.35, 1.38, -4.45), 1.0, 0.0, decor_zone, false)
	if g1 != null:
		_optional_decor_nodes.append(g1)
	if g2 != null:
		_optional_decor_nodes.append(g2)

	var wall_sign_logo_tex := load("res://assets/ui/branding/app_icon.png") as Texture2D
	if wall_sign_logo_tex != null:
		var wall_sign_logo := Sprite3D.new()
		wall_sign_logo.name = "WallSignLogo"
		wall_sign_logo.texture = wall_sign_logo_tex
		wall_sign_logo.pixel_size = 0.00095
		wall_sign_logo.position = Vector3(-1.42, 2.02, -4.34)
		decor_zone.add_child(wall_sign_logo)

	var wall_sign_label := Label3D.new()
	var gs := _gs()
	wall_sign_label.text = (str(gs.shop_name) if gs != null and "shop_name" in gs else "Brew & Bubbles").to_upper()
	wall_sign_label.font_size = 56
	wall_sign_label.outline_size = 10
	wall_sign_label.modulate = Color("#2e5f58")
	wall_sign_label.outline_modulate = Color("#fff9ee")
	wall_sign_label.position = Vector3(0.24, 2.02, -4.34)
	decor_zone.add_child(wall_sign_label)
	if gs != null and gs.has_signal("shop_name_changed"):
		gs.shop_name_changed.connect(func(new_name: String) -> void:
			if is_instance_valid(wall_sign_label):
				wall_sign_label.text = new_name.to_upper()
		)

func _build_furniture_and_props() -> void:
	# ONE shared open-plan shop combining the Archive(3) Café & Laundry GLBs with warm lighting.
	var cafe_zone := _get_or_create_zone("CafeZone")
	var laundry_zone := _get_or_create_zone("LaundryZone")
	var shared_service := _get_or_create_zone("SharedServiceArea")
	var decor_zone := _get_or_create_zone("SharedDecor")

	# Back wall (LaundryZone): coin washer rows + stacked washer/dryers + supplies & sorter.
	var washer_row_1 := _spawn_packed(WASHER_ROW_PROP, Vector3(-2.35, 0.0, -3.72), 1.0, 0.0, laundry_zone, true)
	var washer_row_2 := _spawn_packed(WASHER_ROW_PROP, Vector3(0.45, 0.0, -3.72), 1.0, 0.0, laundry_zone, true)
	var dryer_stack_1 := _spawn_model(LAUNDRY_DIR + "washer-dryer-stack.glb", Vector3(2.35, 0.0, -3.72), 1.0, 0.0, laundry_zone, true)
	var dryer_stack_2 := _spawn_model(LAUNDRY_DIR + "washer-dryer-stack.glb", Vector3(3.35, 0.0, -3.72), 1.0, 0.0, laundry_zone, true)
	_spawn_model(LAUNDRY_DIR + "top-load-washing-machine.glb", Vector3(4.35, 0.0, -3.72), 1.0, 0.0, laundry_zone, true)
	if feedback_manager != null:
		feedback_manager.register_station_prop("washer_0", washer_row_1)
		feedback_manager.register_station_prop("washer_1", washer_row_1)
		feedback_manager.register_station_prop("washer_2", washer_row_2)
		feedback_manager.register_station_prop("washer_3", washer_row_2)
		feedback_manager.register_station_prop("dryer_0", dryer_stack_1)
		feedback_manager.register_station_prop("dryer_1", dryer_stack_2)

	_spawn_model(LAUNDRY_DIR + "laundry-supply-shelf.glb", Vector3(-5.65, 0.0, -4.15), 1.0, 0.0, laundry_zone, true)
	_spawn_model(LAUNDRY_DIR + "soap-vending-box.glb", Vector3(-4.55, 0.0, -4.15), 1.0, 0.0, laundry_zone, false)
	_spawn_model(LAUNDRY_DIR + "three-bag-laundry-sorter.glb", Vector3(5.65, 0.0, -3.95), 1.0, 0.0, laundry_zone, true)
	_spawn_model(LAUNDRY_DIR + "rolling-rail-of-bagged-shirts.glb", Vector3(6.60, 0.0, -2.55), 1.0, -PI * 0.5, laundry_zone, true)

	# Centre (SharedServiceArea): shared open-plan folding counter + laundry baskets.
	_spawn_packed(FOLDING_COUNTER_PROP, Vector3(0.0, 0.0, 0.10), 1.0, 0.0, shared_service, true)
	_spawn_model(LAUNDRY_DIR + "laundry-baskets.glb", Vector3(0.0, 0.0, 0.92), 0.85, 0.0, shared_service, false)

	# Left / Front-Left (CafeZone): connected on the same open floor, no separating wall.
	_spawn_packed(CAFE_COUNTER_PROP, Vector3(-4.35, 0.0, 2.55), 1.0, 0.0, cafe_zone, true)
	_spawn_model(CAFE_DIR + "cake-display-case.glb", Vector3(-2.65, 0.0, 2.55), 1.0, 0.0, cafe_zone, true)
	_spawn_model(CAFE_DIR + "espresso-machine.glb", Vector3(-4.85, 0.94, 2.50), 0.92, 0.0, cafe_zone, false)
	_spawn_model(CAFE_DIR + "coffee-grinder.glb", Vector3(-4.05, 0.94, 2.52), 0.92, 0.0, cafe_zone, false)
	_spawn_model(CAFE_DIR + "coffee-cups.glb", Vector3(-3.55, 0.94, 2.48), 0.90, 0.0, cafe_zone, false)
	_spawn_model(CAFE_DIR + "barista-tools.glb", Vector3(-4.35, 0.94, 2.25), 0.88, 0.0, cafe_zone, false)
	_spawn_model(CAFE_DIR + "pour-over-set.glb", Vector3(-3.65, 0.94, 2.75), 0.90, 0.0, cafe_zone, false)
	_spawn_model(CAFE_DIR + "pastries.glb", Vector3(-2.65, 0.92, 2.55), 0.90, 0.0, cafe_zone, false)
	_build_cashier_register(cafe_zone, Vector3(-3.35, 0.94, 2.52))
	_spawn_model(CAFE_DIR + "menu-board.glb", Vector3(-7.82, 1.45, 2.40), 1.0, PI * 0.5, cafe_zone, false)
	_spawn_packed(BISTRO_TABLE_PROP, Vector3(-6.15, 0.0, -0.95), 1.0, PI * 0.5, cafe_zone, true)
	_spawn_packed(BISTRO_TABLE_PROP, Vector3(-6.15, 0.0, -2.55), 1.0, PI * 0.5, cafe_zone, true)

	# Right Laundry Finishing Zone: drop-off counter, ironing board, wall drying rack, wire cart & 2 waiting chairs.
	var drop_off_prop := _spawn_packed(DROP_OFF_COUNTER_PROP, Vector3(4.35, 0.0, 2.55), 1.0, 0.0, laundry_zone, true)
	var ironing_prop := _spawn_model(LAUNDRY_DIR + "ironing-board-with-iron.glb", Vector3(6.20, 0.0, 0.15), 1.0, PI * 0.5, laundry_zone, true)
	if feedback_manager != null:
		feedback_manager.register_station_prop("folding_1", drop_off_prop)
		feedback_manager.register_station_prop("ironing_board", ironing_prop)
	_spawn_model(LAUNDRY_DIR + "wire-laundry-cart-with-rail.glb", Vector3(2.45, 0.0, 2.70), 1.0, 0.0, laundry_zone, true)
	_spawn_model(LAUNDRY_DIR + "accordion-wall-drying-rack.glb", Vector3(7.72, 1.35, 0.35), 1.0, -PI * 0.5, laundry_zone, false)
	_spawn_model(PROP_DIR + "cafe_chair.glb", Vector3(6.85, 0.0, 2.15), 0.92, -PI * 0.5, laundry_zone, true)
	_spawn_model(PROP_DIR + "cafe_chair.glb", Vector3(6.85, 0.0, 3.10), 0.92, -PI * 0.5, laundry_zone, true)

	# Front cozy waiting lounge (4 extra chairs so every waiting customer has a real seat!).
	_add_box(decor_zone, Vector3(2.98, 0.006, 4.65), Vector3(4.65, 0.012, 1.05), MAT_WALL_MINT, false)
	_add_box(decor_zone, Vector3(2.98, 0.009, 4.65), Vector3(4.40, 0.010, 0.84), MAT_LINEN_CREAM, false)
	for chair_x in [1.10, 2.35, 3.60, 4.85]:
		_spawn_model(PROP_DIR + "cafe_chair.glb", Vector3(chair_x, 0.0, 4.68), 0.92, PI, cafe_zone, true)

	# Potted plants framing the corners without blocking walkways (selective shadows OFF for mobile).
	for plant_pos in [
		Vector3(-7.25, 0.06, -3.75),
		Vector3(7.25, 0.06, -3.75),
		Vector3(-7.15, 0.06, 3.65),
		Vector3(7.15, 0.06, 3.65),
	]:
		var p := _spawn_model(PROP_DIR + "potted_plant.glb", plant_pos, 0.85, 0.0, decor_zone, false)
		if p != null and plant_pos.z > 0.0:
			_optional_decor_nodes.append(p)

func _spawn_staff_and_helper() -> void:
	# Player works the Cashier & Café Counter!
	player_helper = PLAYER_HELPER_SCENE.instantiate() as PlayerHelper
	player_helper.model_path = CHAR_DIR + "staff_barista.glb"
	player_helper.display_name = "Ate Mia (You)"
	player_helper.target_height = 1.68
	player_helper.outfit_tint = Color.WHITE
	player_helper.show_name_label = false
	player_helper.position = Vector3(-3.35, 0.0, 1.50)
	characters_root.add_child(player_helper)

	# 1 Laundry Staff (Kuya Ben) is on duty from Day 1! Extra staff (Tita Rose) can be hired via Upgrades.
	staff_actors.clear()
	_sync_hired_staff(false)

func _on_cashier_checkout_completed(order: OrderData, amount_paid: int, change_given: int) -> void:
	if order == null or order.is_terminal():
		return
	var cashier_spot := ShopNavigation.EXACT_STATION_SPOTS["cashier"]
	if player_helper != null:
		player_helper.perform_work_action(cashier_spot["look_at"], "Paid ₱%d!" % order.quoted_reward, "res://assets/ui/icons/coin.png", 0.9)
	if order_manager.serve_order(order):
		shop_hud.set_status_message("Cashier: Paid ₱%d · Change ₱%d — Salamat, %s!" % [amount_paid, change_given, order.customer_name])

func _build_cashier_register(parent: Node3D, at: Vector3) -> void:
	var reg := Node3D.new()
	reg.name = "CashierRegisterProp"
	reg.position = at
	parent.add_child(reg)

	# Cash drawer base (warm honey wood)
	_add_box(reg, Vector3(0.0, 0.06, 0.0), Vector3(0.46, 0.12, 0.36), MAT_WOOD_TRIM, false)
	# Register upper body (cozy linen cream)
	_add_box(reg, Vector3(0.0, 0.20, -0.02), Vector3(0.40, 0.18, 0.28), MAT_LINEN_CREAM, false)
	# Glowing mint POS screen facing the cashier (-Z)
	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color("#4aa88c")
	screen_mat.emission_enabled = true
	screen_mat.emission = Color("#6ad4b3")
	screen_mat.emission_energy_multiplier = 0.45
	_add_box(reg, Vector3(0.0, 0.34, -0.04), Vector3(0.32, 0.18, 0.05), screen_mat, false)
	# Small coral POS badge on customer side
	_add_box(reg, Vector3(0.0, 0.18, 0.13), Vector3(0.24, 0.06, 0.03), MAT_CORAL_ACCENT, false)

func _sync_hired_staff(announce_new: bool = false) -> void:
	var gs := _gs()
	var staff_catalog: Array[Dictionary] = [
		{
			"always_active": true,
			"upgrade_id": "upgrade_staff_laundry",
			"file": "staff_laundry.glb",
			"name": "Kuya Ben",
			"role": "Laundry",
			"pos": Vector3(-1.70, 0.0, -2.35),
			"rot": PI,
			"h": 1.72,
		},
		{
			"always_active": false,
			"upgrade_id": "upgrade_staff_manager",
			"file": "staff_manager.glb",
			"name": "Tita Rose",
			"role": "Manager",
			"pos": Vector3(4.35, 0.0, 1.40),
			"rot": 0.0,
			"h": 1.66,
		},
	]
	for cfg in staff_catalog:
		var uid: String = str(cfg["upgrade_id"])
		var is_hired: bool = bool(cfg.get("always_active", false)) or (gs != null and bool(gs.has_upgrade(uid)))
		if not is_hired:
			continue
		var already_spawned := false
		for existing in staff_actors:
			if is_instance_valid(existing) and existing.display_name == str(cfg["name"]):
				already_spawned = true
				break
		if already_spawned:
			continue
		var staff := STAFF_SCENE.instantiate() as StaffActor
		staff.model_path = CHAR_DIR + str(cfg["file"])
		staff.display_name = str(cfg["name"])
		staff.staff_role = str(cfg["role"])
		staff.target_height = float(cfg["h"])
		staff.outfit_tint = Color.WHITE
		staff.show_name_label = false
		staff.position = cfg["pos"]
		staff.rotation.y = float(cfg["rot"])
		characters_root.add_child(staff)
		staff.setup_work_ai(order_manager)
		staff.set_movement_paused(_app_paused)
		staff_actors.append(staff)
		if announce_new:
			staff.show_reaction("Reporting for duty!", "res://assets/ui/icons/star.png", 2.4)

func _spawn_packed(packed_scene: PackedScene, at: Vector3, scale_factor: float = 1.0, rot_y: float = 0.0, parent: Node3D = null, cast_shadows: bool = true) -> Node3D:
	if packed_scene == null:
		return null
	var instance := packed_scene.instantiate() as Node3D
	if instance == null:
		return null
	var target_parent: Node3D = parent if parent != null else world
	target_parent.add_child(instance)
	instance.position = at
	instance.rotation.y = rot_y
	instance.scale = Vector3.ONE * scale_factor
	if not cast_shadows:
		_set_shadow_casting(instance, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	return instance

func _spawn_model(res_path: String, at: Vector3, scale_factor: float = 1.0, rot_y: float = 0.0, parent: Node3D = null, cast_shadows: bool = true) -> Node3D:
	if not ResourceLoader.exists(res_path):
		push_warning("Could not find model: " + res_path)
		return null
	var packed_scene := load(res_path) as PackedScene
	if packed_scene == null:
		push_warning("Could not load model: " + res_path)
		return null
	return _spawn_packed(packed_scene, at, scale_factor, rot_y, parent, cast_shadows)

func _set_shadow_casting(node: Node, mode: GeometryInstance3D.ShadowCastingSetting) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = mode
	for child in node.get_children():
		_set_shadow_casting(child, mode)

func _apply_material_override(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for child in node.get_children():
		_apply_material_override(child, mat)

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, cast_shadows: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	if not cast_shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
