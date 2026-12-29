extends Node3D

## Phase 2 Exterior Storefront Preview — ONE cohesive Sampay & Kape (Café + Laundry) façade.
## Uses the project's shared Phase 2 material library and supplied Archive(3) & starter assets.

const SHOP_DIR := "res://assets/models/shop/"
const PROP_DIR := "res://assets/models/props/"
const CAFE_DIR := "res://assets/models/cafe/"
const LAUNDRY_DIR := "res://assets/models/laundry/"

const MAT_WALL_CREAM: Material = preload("res://assets/materials/M_Wall_Cream.tres")
const MAT_WALL_MINT: Material = preload("res://assets/materials/M_Wall_Mint.tres")
const MAT_WOOD_HONEY: Material = preload("res://assets/materials/M_Wood_Honey.tres")
const MAT_WOOD_TRIM: Material = preload("res://assets/materials/M_Wood_Trim.tres")
const MAT_COUNTER_MINT: Material = preload("res://assets/materials/M_Counter_Mint.tres")
const MAT_CORAL_ACCENT: Material = preload("res://assets/materials/M_Coral_Accent.tres")
const MAT_LINEN_CREAM: Material = preload("res://assets/materials/M_Linen_Cream.tres")

func _ready() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#c8dccd")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#ffeed6")
    env.ambient_light_energy = 0.28
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 0.74
    env.tonemap_white = 2.0
    var world_environment := WorldEnvironment.new()
    world_environment.environment = env
    add_child(world_environment)

    # Warm sidewalk + cobblestone curb.
    var ground := MeshInstance3D.new()
    var ground_mesh := PlaneMesh.new()
    ground_mesh.size = Vector2(26.0, 18.0)
    ground.mesh = ground_mesh
    ground.position = Vector3(0.0, -0.02, 1.5)
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color("#d7c9b0")
    ground_mat.roughness = 0.92
    ground.material_override = ground_mat
    ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(ground)

    _add_box(Vector3(0.0, 0.03, 3.35), Vector3(18.0, 0.08, 0.24), MAT_WOOD_TRIM, false)
    _add_box(Vector3(0.0, 0.008, 1.15), Vector3(1.65, 0.016, 0.92), MAT_CORAL_ACCENT, false)
    _add_box(Vector3(0.0, 0.011, 1.15), Vector3(1.40, 0.014, 0.72), MAT_LINEN_CREAM, false)

    # Main building façade: two-tone cream upper + mint lower + warm timber cornice & columns.
    _add_box(Vector3(0.0, 0.72, -0.10), Vector3(10.8, 1.44, 0.42), MAT_WALL_MINT, true)
    _add_box(Vector3(0.0, 2.55, -0.10), Vector3(10.8, 2.26, 0.42), MAT_WALL_CREAM, true)
    _add_box(Vector3(0.0, 1.45, 0.12), Vector3(10.9, 0.10, 0.14), MAT_WOOD_TRIM, false)
    _add_box(Vector3(0.0, 3.74, 0.04), Vector3(11.2, 0.22, 0.72), MAT_WOOD_TRIM, true)
    for col_x in [-5.30, -1.35, 1.35, 5.30]:
        _add_box(Vector3(col_x, 1.85, 0.14), Vector3(0.24, 3.70, 0.20), MAT_WOOD_TRIM, false)

    # Striped mint-and-cream cozy awning above entrance & windows.
    for i in range(9):
        var ax := -4.4 + float(i) * 1.10
        var stripe_mat: Material = MAT_COUNTER_MINT if (i % 2 == 0) else MAT_LINEN_CREAM
        var slat := _add_box(Vector3(ax, 2.68, 0.62), Vector3(1.08, 0.10, 1.05), stripe_mat, true)
        slat.rotation.x = 0.26

    # Two large welcoming storefront windows revealing the warm combined interior glow.
    var window_glass := StandardMaterial3D.new()
    window_glass.albedo_color = Color("#f6ebd2")
    window_glass.emission_enabled = true
    window_glass.emission = Color("#ffe7bd")
    window_glass.emission_energy_multiplier = 0.35
    window_glass.roughness = 0.18
    for wx in [-3.32, 3.32]:
        _add_box(Vector3(wx, 1.56, 0.13), Vector3(3.15, 1.56, 0.12), MAT_WOOD_TRIM, false)
        _add_box(Vector3(wx, 1.56, 0.16), Vector3(2.90, 1.32, 0.08), window_glass, false)
        _add_box(Vector3(wx, 1.56, 0.20), Vector3(0.07, 1.32, 0.08), MAT_WOOD_TRIM, false)
        _add_box(Vector3(wx, 1.56, 0.20), Vector3(2.90, 0.07, 0.08), MAT_WOOD_TRIM, false)
        _add_box(Vector3(wx, 0.76, 0.26), Vector3(3.22, 0.10, 0.24), MAT_WOOD_HONEY, false)

    # Arched central entrance & festive garlands.
    _spawn(SHOP_DIR + "arched_doorway.glb", Vector3(0.0, 0.0, 0.16))
    _spawn(SHOP_DIR + "festive_garland.glb", Vector3(-3.32, 2.38, 0.24))
    _spawn(SHOP_DIR + "festive_garland.glb", Vector3(3.32, 2.38, 0.24))

    # Original Sampay & Kape signage plaque on the upper fascia.
    _add_box(Vector3(0.0, 3.22, 0.22), Vector3(5.20, 0.88, 0.14), MAT_WOOD_TRIM, false)
    _add_box(Vector3(0.0, 3.22, 0.26), Vector3(4.92, 0.68, 0.10), MAT_LINEN_CREAM, false)

    var storefront_logo_tex := load("res://assets/ui/branding/app_icon.png") as Texture2D
    if storefront_logo_tex != null:
        var storefront_logo := Sprite3D.new()
        storefront_logo.name = "StorefrontLogo"
        storefront_logo.texture = storefront_logo_tex
        storefront_logo.pixel_size = 0.00105
        storefront_logo.position = Vector3(-1.92, 3.22, 0.34)
        add_child(storefront_logo)

    var shop_sign_label := Label3D.new()
    shop_sign_label.text = "BREW & BUBBLES"
    shop_sign_label.font_size = 56
    shop_sign_label.outline_size = 6
    shop_sign_label.modulate = Color("#2e5f58")
    shop_sign_label.outline_modulate = Color("#fff9ee")
    shop_sign_label.position = Vector3(0.24, 3.31, 0.34)
    add_child(shop_sign_label)

    var sub_label := Label3D.new()
    sub_label.text = "LAUNDRY & CAFE"
    sub_label.font_size = 24
    sub_label.outline_size = 4
    sub_label.modulate = Color("#9b5a4d")
    sub_label.outline_modulate = Color("#fff9ee")
    sub_label.position = Vector3(0.24, 2.98, 0.34)
    add_child(sub_label)

    # Left sidewalk: Café identity (bistro seating + supplied sidewalk sign + potted plant).
    _spawn(CAFE_DIR + "bistro-table-set.glb", Vector3(-3.25, 0.0, 1.95), 0.95, 0.25)
    _spawn(CAFE_DIR + "sidewalk-sign.glb", Vector3(-1.45, 0.0, 2.10), 1.0, 0.28)
    _spawn(PROP_DIR + "potted_plant.glb", Vector3(-5.15, 0.06, 0.95), 0.92)

    # Right sidewalk: Laundry identity (baskets, clothes rack, potted plant).
    _spawn(LAUNDRY_DIR + "laundry-baskets.glb", Vector3(2.45, 0.0, 1.85), 0.92, -0.20)
    _spawn(PROP_DIR + "clothes_rack.glb", Vector3(3.65, 0.0, 1.35), 0.85, -0.15)
    _spawn(PROP_DIR + "potted_plant.glb", Vector3(5.15, 0.06, 0.95), 0.92)

    var camera := $Camera3D as Camera3D
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 8.8
    camera.near = 0.2
    camera.far = 80.0
    camera.position = Vector3(0.0, 4.6, 13.5)
    camera.look_at(Vector3(0.0, 1.75, 0.3), Vector3.UP)
    camera.current = true

func _add_box(pos: Vector3, size: Vector3, mat: Material, cast_shadows: bool = false) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    mi.position = pos
    mi.material_override = mat
    if not cast_shadows:
        mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mi)
    return mi

func _spawn(res_path: String, at: Vector3, scale_factor: float = 1.0, rot_y: float = 0.0) -> Node3D:
    if not ResourceLoader.exists(res_path):
        push_warning("Could not find storefront model: " + res_path)
        return null
    var packed := load(res_path) as PackedScene
    if packed == null:
        push_warning("Could not load storefront model: " + res_path)
        return null
    var instance := packed.instantiate() as Node3D
    if instance == null:
        return null
    add_child(instance)
    instance.position = at
    instance.rotation.y = rot_y
    instance.scale = Vector3.ONE * scale_factor
    return instance
