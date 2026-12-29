class_name ShopNavigation
extends NavigationRegion3D

## Builds a walkable NavigationMesh for the Sampay & Kape interior at startup
## and spawns matching StaticBody3D colliders for walls and furniture so CharacterBody3D actors
## never clip through walls or stations.

signal navmesh_baked(polygon_count: int)

const SHOP_HALF_W := 7.75
const SHOP_MIN_Z := -4.40
const SHOP_MAX_Z := 5.10

# Obstacle AABBs (center, size) for furniture and walls so both NavigationMesh and physics stay synced.
const FURNITURE_OBSTACLES: Array[Dictionary] = [
	{"name": "Obs_BackMachines", "pos": Vector3(0.0, 0.72, -3.65), "size": Vector3(8.6, 1.44, 1.10)},
	{"name": "Obs_DetergentShelf", "pos": Vector3(-5.85, 1.1, -4.18), "size": Vector3(2.55, 2.2, 0.55)},
	{"name": "Obs_ClothesRack", "pos": Vector3(6.10, 0.9, -3.85), "size": Vector3(2.85, 1.8, 0.80)},
	{"name": "Obs_CentralTable", "pos": Vector3(0.0, 0.57, 0.10), "size": Vector3(3.45, 1.14, 1.40)},
	{"name": "Obs_CoffeeCounter", "pos": Vector3(-4.20, 0.55, 2.55), "size": Vector3(2.82, 1.10, 1.02)},
	{"name": "Obs_CafeTable", "pos": Vector3(-6.15, 0.50, -0.95), "size": Vector3(1.10, 1.00, 1.35)},
	{"name": "Obs_CafeTable2", "pos": Vector3(-6.15, 0.50, -2.55), "size": Vector3(1.10, 1.00, 1.25)},
	{"name": "Obs_FoldingStation", "pos": Vector3(4.35, 0.60, 2.55), "size": Vector3(2.68, 1.20, 1.12)},
	{"name": "Obs_IroningBoard", "pos": Vector3(6.15, 0.45, 0.15), "size": Vector3(0.82, 0.90, 1.32)},
	{"name": "Obs_LaundryBasket", "pos": Vector3(2.35, 0.38, 2.70), "size": Vector3(0.85, 0.76, 0.68)},
]

# Interactive station definitions for PlayerHelper tap-to-move.
const STATIONS: Array[Dictionary] = [
	{
		"id": "coffee_counter", "label": "Coffee Counter",
		"center": Vector3(-4.20, 0.55, 2.55), "hit_radius": 1.65,
		"stand_pos": Vector3(-4.20, 0.0, 1.50), "look_at": Vector3(-4.20, 0.8, 2.55),
	},
	{
		"id": "washers_row", "label": "Washers & Dryers",
		"center": Vector3(0.0, 0.72, -3.65), "hit_radius": 4.30,
		"stand_pos": Vector3(0.0, 0.0, -2.25), "look_at": Vector3(0.0, 0.8, -3.65),
	},
	{
		"id": "central_folding", "label": "Central Folding Table",
		"center": Vector3(0.0, 0.57, 0.10), "hit_radius": 1.95,
		"stand_pos": Vector3(0.0, 0.0, -1.25), "look_at": Vector3(0.0, 0.8, 0.10),
	},
	{
		"id": "right_folding", "label": "Drop-off & Folding",
		"center": Vector3(4.35, 0.60, 2.55), "hit_radius": 1.85,
		"stand_pos": Vector3(4.35, 0.0, 1.40), "look_at": Vector3(4.35, 0.8, 2.55),
	},
	{
		"id": "ironing_board", "label": "Ironing Board",
		"center": Vector3(6.20, 0.45, 0.15), "hit_radius": 1.15,
		"stand_pos": Vector3(5.25, 0.0, 0.15), "look_at": Vector3(6.20, 0.7, 0.15),
	},
]

# Exact per-machine stand & look coordinates matching the 3D props and FeedbackManager VFX.
const EXACT_STATION_SPOTS: Dictionary = {
	"washer_0": {
		"id": "washer_0", "zone": "washers_row", "label": "Washer #1",
		"center": Vector3(-3.00, 0.72, -3.65),
		"stand_pos": Vector3(-3.00, 0.0, -2.35), "look_at": Vector3(-3.00, 0.85, -3.65),
	},
	"washer_1": {
		"id": "washer_1", "zone": "washers_row", "label": "Washer #2",
		"center": Vector3(-1.70, 0.72, -3.65),
		"stand_pos": Vector3(-1.70, 0.0, -2.35), "look_at": Vector3(-1.70, 0.85, -3.65),
	},
	"washer_2": {
		"id": "washer_2", "zone": "washers_row", "label": "Washer #3",
		"center": Vector3(-0.20, 0.72, -3.65),
		"stand_pos": Vector3(-0.20, 0.0, -2.35), "look_at": Vector3(-0.20, 0.85, -3.65),
	},
	"washer_3": {
		"id": "washer_3", "zone": "washers_row", "label": "Washer #4",
		"center": Vector3(1.10, 0.72, -3.65),
		"stand_pos": Vector3(1.10, 0.0, -2.35), "look_at": Vector3(1.10, 0.85, -3.65),
	},
	"dryer_0": {
		"id": "dryer_0", "zone": "washers_row", "label": "Dryer #1",
		"center": Vector3(2.35, 0.95, -3.65),
		"stand_pos": Vector3(2.35, 0.0, -2.35), "look_at": Vector3(2.35, 0.95, -3.65),
	},
	"dryer_1": {
		"id": "dryer_1", "zone": "washers_row", "label": "Dryer #2",
		"center": Vector3(3.35, 0.95, -3.65),
		"stand_pos": Vector3(3.35, 0.0, -2.35), "look_at": Vector3(3.35, 0.95, -3.65),
	},
	"folding_0": {
		"id": "folding_0", "zone": "central_folding", "label": "Central Folding Table",
		"center": Vector3(0.0, 0.57, 0.10),
		"stand_pos": Vector3(0.0, 0.0, -1.25), "look_at": Vector3(0.0, 0.80, 0.10),
	},
	"folding_1": {
		"id": "folding_1", "zone": "right_folding", "label": "Drop-off & Folding",
		"center": Vector3(4.35, 0.60, 2.55),
		"stand_pos": Vector3(4.35, 0.0, 1.40), "look_at": Vector3(4.35, 0.80, 2.55),
	},
	"espresso_0": {
		"id": "espresso_0", "zone": "coffee_counter", "label": "Café & Espresso Counter",
		"center": Vector3(-4.55, 0.95, 2.52),
		"stand_pos": Vector3(-4.55, 0.0, 1.50), "look_at": Vector3(-4.55, 0.95, 2.52),
	},
	"cashier": {
		"id": "cashier", "zone": "coffee_counter", "label": "Cashier Register",
		"center": Vector3(-3.35, 0.95, 2.52),
		"stand_pos": Vector3(-3.35, 0.0, 1.50), "look_at": Vector3(-3.35, 0.95, 2.52),
	},
	"ironing_board": {
		"id": "ironing_board", "zone": "ironing_board", "label": "Ironing Board",
		"center": Vector3(6.20, 0.85, 0.15),
		"stand_pos": Vector3(5.25, 0.0, 0.15), "look_at": Vector3(6.20, 0.85, 0.15),
	},
}

static func get_station_spot_by_id(station_id: String) -> Dictionary:
	if EXACT_STATION_SPOTS.has(station_id):
		return EXACT_STATION_SPOTS[station_id]
	for st in STATIONS:
		if str(st["id"]) == station_id:
			return st
	return {}

static func _find_first_free_station_id(order_mgr: OrderManager, kind: String, fallback_id: String) -> String:
	if order_mgr != null:
		for sid in order_mgr.stations:
			var info: Dictionary = order_mgr.stations[sid]
			if str(info.get("kind", "")) == kind and str(info.get("occupied_by", "")).is_empty():
				if EXACT_STATION_SPOTS.has(sid):
					return str(sid)
	return fallback_id

static func get_exact_station_for_order(order: OrderData, order_mgr: OrderManager = null) -> Dictionary:
	if order == null:
		return {}
	# All completed orders check out & pay at the Cashier Register!
	if order.state == OrderData.OrderState.READY_FOR_HANDOVER:
		return EXACT_STATION_SPOTS["cashier"]
	if order.service_type == OrderData.ServiceType.LAUNDRY:
		if order.state == OrderData.OrderState.NEW:
			return EXACT_STATION_SPOTS["cashier"]
		match order.laundry_step:
			OrderData.LaundryStep.RECEIVE:
				var wid := _find_first_free_station_id(order_mgr, "washer", "washer_0")
				return EXACT_STATION_SPOTS[wid]
			OrderData.LaundryStep.WASH:
				if order.step_timer_finished:
					var did := _find_first_free_station_id(order_mgr, "dryer", "dryer_0")
					return EXACT_STATION_SPOTS[did]
				if EXACT_STATION_SPOTS.has(order.assigned_station_id):
					return EXACT_STATION_SPOTS[order.assigned_station_id]
				return EXACT_STATION_SPOTS["washer_0"]
			OrderData.LaundryStep.DRY:
				if order.step_timer_finished:
					var fid := _find_first_free_station_id(order_mgr, "folding", "folding_0")
					return EXACT_STATION_SPOTS[fid]
				if EXACT_STATION_SPOTS.has(order.assigned_station_id):
					return EXACT_STATION_SPOTS[order.assigned_station_id]
				return EXACT_STATION_SPOTS["dryer_0"]
			OrderData.LaundryStep.FOLD:
				if EXACT_STATION_SPOTS.has(order.assigned_station_id):
					return EXACT_STATION_SPOTS[order.assigned_station_id]
				return EXACT_STATION_SPOTS["folding_0"]
			OrderData.LaundryStep.HANDOVER:
				return EXACT_STATION_SPOTS["cashier"]
	if order.state == OrderData.OrderState.NEW:
		return EXACT_STATION_SPOTS["cashier"]
	return EXACT_STATION_SPOTS["espresso_0"]

var _colliders_root: Node3D
var baked_polygon_count: int = 0

func build_and_bake() -> void:
	_build_physics_colliders()
	_bake_navmesh()

func find_station_at(world_pos: Vector3) -> Dictionary:
	var flat_pos := Vector3(world_pos.x, 0.0, world_pos.z)
	var best_station: Dictionary = {}
	var best_dist := INF
	for st in STATIONS:
		var c: Vector3 = st["center"]
		var d := Vector2(flat_pos.x - c.x, flat_pos.z - c.z).length()
		if d <= float(st["hit_radius"]) and d < best_dist:
			best_dist = d
			best_station = st
	return best_station

func clamp_to_shop(world_pos: Vector3) -> Vector3:
	return Vector3(
		clampf(world_pos.x, -SHOP_HALF_W + 0.45, SHOP_HALF_W - 0.45),
		0.0,
		clampf(world_pos.z, SHOP_MIN_Z + 0.45, SHOP_MAX_Z - 0.45)
	)

func _build_physics_colliders() -> void:
	if _colliders_root != null:
		_colliders_root.queue_free()
	_colliders_root = Node3D.new()
	_colliders_root.name = "ShopColliders"
	add_child(_colliders_root)

	# Outer shop boundary walls (keeps characters inside the shop).
	_add_static_box("Wall_Back", Vector3(0.0, 1.35, -4.60), Vector3(16.2, 2.7, 0.30))
	_add_static_box("Wall_Front", Vector3(0.0, 1.35, 5.45), Vector3(16.2, 2.7, 0.30))
	_add_static_box("Wall_Left", Vector3(-8.05, 1.35, 0.40), Vector3(0.30, 2.7, 10.4))
	_add_static_box("Wall_Right", Vector3(8.05, 1.35, 0.40), Vector3(0.30, 2.7, 10.4))

	# Furniture obstacles.
	for obs in FURNITURE_OBSTACLES:
		_add_static_box(obs["name"], obs["pos"], obs["size"])

func _add_static_box(box_name: String, center: Vector3, box_size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = box_name
	body.position = center
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape_node.shape = box
	body.add_child(shape_node)
	_colliders_root.add_child(body)

func _bake_navmesh() -> void:
	var map_rid := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map_rid, 0.20)
	NavigationServer3D.map_set_cell_height(map_rid, 0.10)

	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_radius = 0.40
	nav_mesh.agent_height = 1.70
	nav_mesh.agent_max_climb = 0.20
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.cell_size = 0.20
	nav_mesh.cell_height = 0.10

	var source_data := NavigationMeshSourceGeometryData3D.new()

	# Walkable floor plane (15.5m x 9.6m) added procedurally on CPU (no RenderingServer readback).
	var floor_xform := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, (SHOP_MIN_Z + SHOP_MAX_Z) * 0.5))
	source_data.add_faces(_make_floor_faces(Vector2(SHOP_HALF_W * 2.0, SHOP_MAX_Z - SHOP_MIN_Z)), floor_xform)

	# Cut out furniture obstacles as solid CPU geometry so the navmesh routes cleanly around them.
	for obs in FURNITURE_OBSTACLES:
		var xform := Transform3D(Basis.IDENTITY, obs["pos"])
		source_data.add_faces(_make_box_faces(obs["size"]), xform)

	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, source_data)
	navigation_mesh = nav_mesh
	baked_polygon_count = nav_mesh.get_polygon_count()
	navmesh_baked.emit(baked_polygon_count)

func _make_floor_faces(size: Vector2) -> PackedVector3Array:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var a := Vector3(-hx, 0.0, -hz)
	var b := Vector3(hx, 0.0, -hz)
	var c := Vector3(hx, 0.0, hz)
	var d := Vector3(-hx, 0.0, hz)
	return PackedVector3Array([a, b, c, a, c, d])

func _make_box_faces(size: Vector3) -> PackedVector3Array:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var v000 := Vector3(-hx, -hy, -hz)
	var v100 := Vector3(hx, -hy, -hz)
	var v110 := Vector3(hx, hy, -hz)
	var v010 := Vector3(-hx, hy, -hz)
	var v001 := Vector3(-hx, -hy, hz)
	var v101 := Vector3(hx, -hy, hz)
	var v111 := Vector3(hx, hy, hz)
	var v011 := Vector3(-hx, hy, hz)
	return PackedVector3Array([
		# +Y top
		v010, v110, v111, v010, v111, v011,
		# -Y bottom
		v001, v101, v100, v001, v100, v000,
		# +Z front
		v001, v011, v111, v001, v111, v101,
		# -Z back
		v100, v110, v010, v100, v010, v000,
		# +X right
		v101, v111, v110, v101, v110, v100,
		# -X left
		v000, v010, v011, v000, v011, v001,
	])
