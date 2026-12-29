class_name NeighborhoodCatalog
extends RefCounted

## Centralized Phase 6 data catalog for Sampay & Kape:
## - 8 original regular neighborhood customers (personalities, favourites, 3 cozy story beats each)
## - Friendship levels & thresholds (no decay, no daily login pressure)
## - Fair 3-goal daily sets tailored to unlocked day mechanics
## - Data-driven neighborhood cosmetic/story unlocks

const FRIENDSHIP_LEVELS: Array[Dictionary] = [
    {"level": 0, "name": "New Face", "min_points": 0},
    {"level": 1, "name": "Familiar", "min_points": 25},
    {"level": 2, "name": "Friendly", "min_points": 60},
    {"level": 3, "name": "Good Neighbor", "min_points": 110},
    {"level": 4, "name": "Close Community Friend", "min_points": 175},
]

const RAPPORT_SERVICE_COMPLETE: int = 12
const RAPPORT_FAVOURITE_BONUS: int = 8
const RAPPORT_COMBO_BONUS: int = 15
const RAPPORT_STORY_COMPLETE: int = 10

const REGULARS: Array[Dictionary] = [
    {
        "id": "ate_mia",
        "name": "Ate Mia",
        "role": "Neighborhood Baker",
        "model": "customer_mina.glb",
        "height": 1.66,
        "trait": "Warm & Organized",
        "bio": "Runs a cozy home oven down the street and is always prepping treats for the barangay.",
        "greeting": "Good morning! Smells like fresh coffee and clean cotton in here.",
        "fav_laundry": "everyday_clothes",
        "fav_coffee": "milk_coffee",
        "fav_coffee_line": "Your usual creamy milk coffee, Ate Mia — extra comforting!",
        "fav_laundry_line": "Freshly folded aprons and everyday clothes, ready for baking!",
        "preferred_service": "combo",
        "patience": 34.0,
        "stories": [
            {
                "id": "ate_mia_1", "req_level": 1, "title": "Flour on the Apron",
                "lines": [
                    "Ate Mia: I stayed up glazing pandesal for Saturday's barangay bake table.",
                    "Ate Mia: Thank you for getting my baking aprons spotless—and that milk coffee kept me smiling!"
                ]
            },
            {
                "id": "ate_mia_2", "req_level": 2, "title": "Asking for a Hand",
                "lines": [
                    "Ate Mia: I used to think I had to bake every tray all by myself.",
                    "Ate Mia: Talking with neighbors while waiting for the dryer reminded me it's okay to share the work."
                ]
            },
            {
                "id": "ate_mia_3", "req_level": 3, "title": "Warm Bake Sale Morning",
                "lines": [
                    "Ate Mia: Everyone pitched in—Jun painted our sign and Nina brought table flowers!",
                    "Ate Mia: Brew & Bubbles really brought our whole street together."
                ]
            },
        ],
    },
    {
        "id": "kuya_ben",
        "name": "Kuya Ben",
        "role": "Bicycle Repairman",
        "model": "customer_ren.glb",
        "height": 1.72,
        "trait": "Practical & Calm",
        "bio": "Keeps every bicycle chain and neighborhood noticeboard on the block running smoothly.",
        "greeting": "Morning! Just dropping off my shop towels before the gears start turning.",
        "fav_laundry": "towels",
        "fav_coffee": "brewed_coffee",
        "fav_coffee_line": "Hot Kapeng Barako just how you like it, Kuya Ben!",
        "fav_laundry_line": "Crisp, fluffy shop towels—ready for the next repair!",
        "preferred_service": "laundry",
        "patience": 32.0,
        "stories": [
            {
                "id": "kuya_ben_1", "req_level": 1, "title": "Wobbly Noticeboard",
                "lines": [
                    "Kuya Ben: The wooden bulletin board by the corner store has a loose hinge.",
                    "Kuya Ben: Give me a strong brewed coffee and ten minutes with a screwdriver—good as new."
                ]
            },
            {
                "id": "kuya_ben_2", "req_level": 2, "title": "Saturday Tool Table",
                "lines": [
                    "Kuya Ben: Three kids brought their squeaky bikes by my porch this week.",
                    "Kuya Ben: Maybe I'll host a free tire-pump morning right after my laundry cycle."
                ]
            },
            {
                "id": "kuya_ben_3", "req_level": 3, "title": "Rolling Together",
                "lines": [
                    "Kuya Ben: Our little repair day fixed seven bicycles and one stubborn umbrella!",
                    "Kuya Ben: Appreciate you keeping my work towels clean through all of it."
                ]
            },
        ],
    },
    {
        "id": "tita_rose",
        "name": "Tita Rose",
        "role": "Plant Enthusiast",
        "model": "customer_tala.glb",
        "height": 1.67,
        "trait": "Cheerful & Patient",
        "bio": "Tends windowsill herbs and shares propagation cuttings with anyone who asks.",
        "greeting": "Hello, dear! Your corner plants are looking so healthy today.",
        "fav_laundry": "delicate_garments",
        "fav_coffee": "iced_coffee",
        "fav_coffee_line": "Refreshing Iced Kape for you, Tita Rose!",
        "fav_laundry_line": "Gentle care on your delicate linens, Tita Rose!",
        "preferred_service": "combo",
        "patience": 36.0,
        "stories": [
            {
                "id": "tita_rose_1", "req_level": 1, "title": "Sunny Windowsill",
                "lines": [
                    "Tita Rose: Basil and calamansi love the soft morning light coming through your shop windows.",
                    "Tita Rose: I'll bring you a little clay pot cutting next time I drop off my shawls."
                ]
            },
            {
                "id": "tita_rose_2", "req_level": 2, "title": "Community Plant Corner",
                "lines": [
                    "Tita Rose: Neighbors have started swapping extra seedlings beside the café bench.",
                    "Tita Rose: Nothing makes a street feel welcoming like green leaves and iced coffee."
                ]
            },
            {
                "id": "tita_rose_3", "req_level": 3, "title": "In Full Bloom",
                "lines": [
                    "Tita Rose: Even Kuya Ben asked how to keep his mint plant thriving!",
                    "Tita Rose: Thank you for always giving our little green corner a warm home."
                ]
            },
        ],
    },
    {
        "id": "jun",
        "name": "Jun",
        "role": "Student Illustrator",
        "model": "customer_jules.glb",
        "height": 1.71,
        "trait": "Creative & Curious",
        "bio": "Sketches cozy street scenes in a pocket notebook while sipping iced coffee.",
        "greeting": "Hey! Mind if I sketch by the café table while my hoodie washes?",
        "fav_laundry": "everyday_clothes",
        "fav_coffee": "iced_coffee",
        "fav_coffee_line": "One cold Iced Kape to fuel your sketchbook, Jun!",
        "fav_laundry_line": "Clean, paint-free everyday clothes ready to wear!",
        "preferred_service": "coffee",
        "patience": 30.0,
        "stories": [
            {
                "id": "jun_1", "req_level": 1, "title": "Sketchbook Corner",
                "lines": [
                    "Jun: I've been drawing the spinning washers and coffee steam—this place has the best colors.",
                    "Jun: Sorry if I forget my pencil on the counter sometimes!"
                ]
            },
            {
                "id": "jun_2", "req_level": 2, "title": "Barangay Festival Poster",
                "lines": [
                    "Jun: Ate Mia asked me to illustrate the poster for the neighborhood weekend market.",
                    "Jun: Sitting here with an iced coffee helped me nail the warm pastel palette."
                ]
            },
            {
                "id": "jun_3", "req_level": 3, "title": "Framed on the Wall",
                "lines": [
                    "Jun: The poster is up on Kuya Ben's newly fixed noticeboard!",
                    "Jun: I drew a tiny Brew & Bubbles cup right in the corner as a thank-you."
                ]
            },
        ],
    },
    {
        "id": "lola_nena",
        "name": "Lola Nena",
        "role": "Retired Seamstress",
        "model": "customer_lola.glb",
        "height": 1.62,
        "trait": "Thoughtful & Witty",
        "bio": "Mends buttons, shares gentle wisdom, and appreciates carefully folded fabric.",
        "greeting": "Take your time, apo. Good coffee and neat folds are worth waiting for.",
        "fav_laundry": "delicate_garments",
        "fav_coffee": "brewed_coffee",
        "fav_coffee_line": "Warm Kapeng Barako for you, Lola Nena!",
        "fav_laundry_line": "Delicate garments folded crisp and neat, just how you taught us!",
        "preferred_service": "laundry",
        "patience": 40.0,
        "stories": [
            {
                "id": "lola_nena_1", "req_level": 1, "title": "The Brass Thimble",
                "lines": [
                    "Lola Nena: I've kept the same little brass thimble for forty years of mending.",
                    "Lola Nena: You can always tell when someone cares about clothes by how gently they fold them."
                ]
            },
            {
                "id": "lola_nena_2", "req_level": 2, "title": "Teaching a Stitch",
                "lines": [
                    "Lola Nena: Nina stopped by my porch yesterday to learn how to hem ribbon aprons.",
                    "Lola Nena: Passing on a simple craft feels better than keeping it in a drawer."
                ]
            },
            {
                "id": "lola_nena_3", "req_level": 3, "title": "Patchwork Memories",
                "lines": [
                    "Lola Nena: We stitched a little table runner from leftover pastel scraps for your café!",
                    "Lola Nena: Thank you for always making this shop feel like family."
                ]
            },
        ],
    },
    {
        "id": "marco",
        "name": "Marco",
        "role": "Local Delivery Rider",
        "model": "customer_iko.glb",
        "height": 1.70,
        "trait": "Energetic & Dependable",
        "bio": "Knows every shortcut in the neighborhood and stops by for quick coffee breaks.",
        "greeting": "Quick pit stop! Laundry in, coffee up, and back on the road!",
        "fav_laundry": "everyday_clothes",
        "fav_coffee": "milk_coffee",
        "fav_coffee_line": "Creamy Milk Kape ready for the road, Marco!",
        "fav_laundry_line": "Fresh riding shirts folded and ready to go!",
        "preferred_service": "combo",
        "patience": 28.0,
        "stories": [
            {
                "id": "marco_1", "req_level": 1, "title": "Morning Route",
                "lines": [
                    "Marco: I deliver groceries for three seniors along Maple Street before 9 AM.",
                    "Marco: Stopping here for a quick milk coffee is the best part of my route."
                ]
            },
            {
                "id": "marco_2", "req_level": 2, "title": "Neighborhood Express",
                "lines": [
                    "Marco: Kuya Ben tuned my brakes and Ate Mia sent along warm rolls for the route.",
                    "Marco: Turns out a delivery run works even better when everyone looks out for each other."
                ]
            },
            {
                "id": "marco_3", "req_level": 3, "title": "On Time, Every Time",
                "lines": [
                    "Marco: Every parcel for the community market arrived right on schedule!",
                    "Marco: Couldn't have done it without clean shirts and your coffee."
                ]
            },
        ],
    },
    {
        "id": "nina",
        "name": "Nina",
        "role": "Flower Stall Helper",
        "model": "customer_child.glb",
        "height": 1.60,
        "trait": "Kind & Detail-Oriented",
        "bio": "Arranges cheerful sampaguita and pastel bouquets at the corner flower stall.",
        "greeting": "Hi! I brought a little floral sunshine with my laundry basket today.",
        "fav_laundry": "delicate_garments",
        "fav_coffee": "iced_coffee",
        "fav_coffee_line": "Cool Iced Kape for you, Nina!",
        "fav_laundry_line": "Soft, spotless delicate wraps ready for the flower stall!",
        "preferred_service": "combo",
        "patience": 34.0,
        "stories": [
            {
                "id": "nina_1", "req_level": 1, "title": "Ribbon & Stems",
                "lines": [
                    "Nina: Tying bouquets gets pollen on my favorite linen apron every afternoon.",
                    "Nina: I love sitting by your bistro table while the delicate cycle runs."
                ]
            },
            {
                "id": "nina_2", "req_level": 2, "title": "Market Garlands",
                "lines": [
                    "Nina: Lola Nena showed me how to stitch fabric bunting to match our paper flowers.",
                    "Nina: It's going to look so cheerful above the neighborhood stalls!"
                ]
            },
            {
                "id": "nina_3", "req_level": 3, "title": "Celebration Bouquet",
                "lines": [
                    "Nina: I saved a small pastel bouquet for Brew & Bubbles's counter.",
                    "Nina: Thank you for making every wait feel like a little holiday."
                ]
            },
        ],
    },
    {
        "id": "elias",
        "name": "Elias",
        "role": "Bookshop Helper",
        "model": "customer_ren.glb",
        "height": 1.71,
        "trait": "Gentle & Observant",
        "bio": "Curates second-hand novels and dreams of a cozy neighborhood book exchange.",
        "greeting": "Good day. Nothing pairs better with a paperback than freshly brewed coffee.",
        "fav_laundry": "everyday_clothes",
        "fav_coffee": "brewed_coffee",
        "fav_coffee_line": "A quiet cup of Kapeng Barako for your reading break, Elias!",
        "fav_laundry_line": "Crisp everyday wear, neatly pressed and folded!",
        "preferred_service": "coffee",
        "patience": 38.0,
        "stories": [
            {
                "id": "elias_1", "req_level": 1, "title": "Dog-Eared Pages",
                "lines": [
                    "Elias: Customers keep asking where to trade finished paperbacks in the neighborhood.",
                    "Elias: Waiting for laundry here gave me an idea for a little free book shelf."
                ]
            },
            {
                "id": "elias_2", "req_level": 2, "title": "The Book Crate",
                "lines": [
                    "Elias: Kuya Ben sanded a wooden crate and Jun painted tiny coffee cups on the side.",
                    "Elias: We already have twelve novels ready to share!"
                ]
            },
            {
                "id": "elias_3", "req_level": 3, "title": "Chapter One",
                "lines": [
                    "Elias: Three neighbors borrowed books while waiting for their dryer today!",
                    "Elias: Your shop has become everyone's favorite reading nook."
                ]
            },
        ],
    },
]

const NEIGHBORHOOD_UNLOCKS: Array[Dictionary] = [
    {
        "id": "unlock_herb_shelf",
        "title": "Tita Rose's Herb Shelf",
        "description": "Discover 3 neighborhood regulars in your Journal.",
        "req_type": "discovered",
        "req_value": 3,
    },
    {
        "id": "unlock_festival_poster",
        "title": "Jun's Market Poster",
        "description": "Complete 2 neighbor story moments.",
        "req_type": "stories",
        "req_value": 2,
    },
    {
        "id": "unlock_patchwork_runner",
        "title": "Lola Nena's Table Runner",
        "description": "Reach Friendly (Lv 2) with any 2 regulars.",
        "req_type": "friendly_count",
        "req_value": 2,
    },
    {
        "id": "unlock_book_nook",
        "title": "Elias's Mini Book Nook",
        "description": "Complete 6 neighbor story moments.",
        "req_type": "stories",
        "req_value": 6,
    },
]

static func get_regular(customer_id: String) -> Dictionary:
    for r in REGULARS:
        if r["id"] == customer_id:
            return r
    return {}

static func get_level_for_points(points: int) -> Dictionary:
    var current: Dictionary = FRIENDSHIP_LEVELS[0]
    for lv in FRIENDSHIP_LEVELS:
        if points >= int(lv["min_points"]):
            current = lv
    return current

static func get_next_level_threshold(points: int) -> int:
    for lv in FRIENDSHIP_LEVELS:
        if int(lv["min_points"]) > points:
            return int(lv["min_points"])
    return int(FRIENDSHIP_LEVELS[FRIENDSHIP_LEVELS.size() - 1]["min_points"])

static func build_daily_goals_for_day(day_number: int) -> Array[Dictionary]:
    # Always returns exactly 3 fair, achievable goals using only unlocked mechanics — including an engaging Shop Upgrade goal!
    if day_number <= 1:
        return [
            {"id": "d%d_laundry_1" % day_number, "type": "laundry", "title": "First Clean Load", "desc": "Complete 1 laundry service.", "target": 1, "reward": 20},
            {"id": "d%d_laundry_2" % day_number, "type": "laundry", "title": "Fresh & Folded", "desc": "Complete 2 laundry services.", "target": 2, "reward": 25},
            {"id": "d%d_upgrade_1" % day_number, "type": "upgrade", "title": "Upgrade Your Shop!", "desc": "Buy 1 equipment upgrade in the Equip menu.", "target": 1, "reward": 40},
        ]
    elif day_number == 2:
        return [
            {"id": "d%d_laundry_2" % day_number, "type": "laundry", "title": "Sparkling Wash", "desc": "Complete 2 laundry services.", "target": 2, "reward": 25},
            {"id": "d%d_coffee_2" % day_number, "type": "coffee", "title": "Morning Brew", "desc": "Serve 2 coffee drinks.", "target": 2, "reward": 25},
            {"id": "d%d_upgrade_1" % day_number, "type": "upgrade", "title": "Level Up Equipment", "desc": "Buy 1 shop upgrade in the Equip menu.", "target": 1, "reward": 40},
        ]
    else:
        return [
            {"id": "d%d_laundry_2" % day_number, "type": "laundry", "title": "Steady Spin", "desc": "Complete 2 laundry services.", "target": 2, "reward": 25},
            {"id": "d%d_combo_1" % day_number, "type": "combo", "title": "Kape Habang Antay", "desc": "Complete 1 Laundry + Kape combo.", "target": 1, "reward": 35},
            {"id": "d%d_upgrade_1" % day_number, "type": "upgrade", "title": "Grow Your Business", "desc": "Buy 1 shop upgrade in the Equip menu.", "target": 1, "reward": 45},
        ]
