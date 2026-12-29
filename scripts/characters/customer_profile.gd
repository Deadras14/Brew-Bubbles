class_name CustomerProfile
extends Resource

## Data profile for the 8 original Sampay & Kape neighborhood regulars.
## Populated directly from NeighborhoodCatalog (all using cozy human-like chibi models).

@export var profile_id: String = ""
@export var display_name: String = ""
@export_file("*.glb") var model_path: String = ""
@export var target_height: float = 1.69
@export var outfit_palette: String = ""
@export var outfit_tint: Color = Color.WHITE
@export var preferred_service: String = "combo"
@export var favourite_drink: String = "milk_coffee"
@export var favourite_laundry: String = "everyday_clothes"
@export var patience_seconds: float = 32.0
@export var personality_tags: PackedStringArray = PackedStringArray()
@export var story_flags: PackedStringArray = PackedStringArray()

static func create_starter_cast() -> Array[CustomerProfile]:
    var cast: Array[CustomerProfile] = []
    for d in NeighborhoodCatalog.REGULARS:
        var p := CustomerProfile.new()
        p.profile_id = str(d["id"])
        p.display_name = str(d["name"])
        p.model_path = "res://assets/models/characters/" + str(d["model"])
        p.target_height = float(d["height"])
        p.outfit_palette = str(d["trait"])
        p.outfit_tint = Color.WHITE
        p.preferred_service = str(d["preferred_service"])
        p.favourite_drink = str(d["fav_coffee"])
        p.favourite_laundry = str(d["fav_laundry"])
        p.patience_seconds = float(d["patience"])
        p.personality_tags = PackedStringArray([str(d["trait"]), str(d["role"])])
        p.story_flags = PackedStringArray()
        cast.append(p)
    return cast
