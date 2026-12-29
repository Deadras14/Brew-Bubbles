class_name GameBalance
extends RefCounted

## Centralized gameplay balance, catalog, recipe, and Day 1-5 configuration for Sampay & Kape.
## All prices, durations, patience allowances, and combo rewards live here (no scattered magic numbers).

const STARTING_COINS: int = 250
const DEFAULT_SHOP_NAME: String = "Brew & Bubbles"
const COMBO_BONUS_COINS: int = 15
const DEFAULT_DAY_DURATION_SECONDS: float = 210.0 # 3.5 minutes (8:00 AM -> 6:00 PM)
const MAX_ACTIVE_ORDERS: int = 4

# Station counts matching the 3D shop interior.
const WASHER_COUNT: int = 4
const DRYER_COUNT: int = 2
const FOLDING_STATION_COUNT: int = 2
const ESPRESSO_MACHINE_COUNT: int = 1

# Laundry service catalog.
const LAUNDRY_CATALOG: Dictionary = {
    "everyday_clothes": {
        "id": "everyday_clothes",
        "title": "Everyday Clothes",
        "wash_time": 4.5,
        "dry_time": 4.0,
        "fold_time": 1.8,
        "reward": 30,
        "patience": 75.0,
        "day_introduced": 1,
    },
    "towels": {
        "id": "towels",
        "title": "Fluffy Towels",
        "wash_time": 5.5,
        "dry_time": 5.0,
        "fold_time": 2.0,
        "reward": 38,
        "patience": 80.0,
        "day_introduced": 4,
    },
    "delicate_garments": {
        "id": "delicate_garments",
        "title": "Delicate Garments",
        "wash_time": 6.0,
        "dry_time": 4.5,
        "fold_time": 2.2,
        "reward": 45,
        "patience": 85.0,
        "day_introduced": 5,
    },
}

# Café menu catalog (Coffee, Cakes & Pastries — priced in Philippine Pesos ₱).
const COFFEE_MENU: Dictionary = {
    "brewed_coffee": {
        "id": "brewed_coffee",
        "category": "coffee",
        "title": "Kapeng Barako",
        "brew_time": 2.8,
        "required_topping": "none",
        "topping_label": "Serve Black",
        "reward": 45,
        "patience": 60.0,
        "day_introduced": 1,
    },
    "milk_coffee": {
        "id": "milk_coffee",
        "category": "coffee",
        "title": "Creamy Milk Latte",
        "brew_time": 3.0,
        "required_topping": "milk",
        "topping_label": "Add Milk",
        "reward": 65,
        "patience": 65.0,
        "day_introduced": 1,
    },
    "iced_coffee": {
        "id": "iced_coffee",
        "category": "coffee",
        "title": "Iced Kape",
        "brew_time": 3.2,
        "required_topping": "ice",
        "topping_label": "Add Ice",
        "reward": 75,
        "patience": 65.0,
        "day_introduced": 1,
    },
    "ube_cake": {
        "id": "ube_cake",
        "category": "cake",
        "title": "Ube Velvet Cake",
        "brew_time": 1.8,
        "required_topping": "none",
        "topping_label": "Plate Cake",
        "reward": 85,
        "patience": 65.0,
        "day_introduced": 1,
    },
    "choco_cake": {
        "id": "choco_cake",
        "category": "cake",
        "title": "Mocha Choco Cake",
        "brew_time": 1.8,
        "required_topping": "none",
        "topping_label": "Plate Cake",
        "reward": 95,
        "patience": 65.0,
        "day_introduced": 1,
    },
    "ensaymada": {
        "id": "ensaymada",
        "category": "pastry",
        "title": "Cheesy Ensaymada",
        "brew_time": 1.6,
        "required_topping": "none",
        "topping_label": "Serve Pastry",
        "reward": 55,
        "patience": 65.0,
        "day_introduced": 1,
    },
    "butter_croissant": {
        "id": "butter_croissant",
        "category": "pastry",
        "title": "Butter Croissant",
        "brew_time": 1.6,
        "required_topping": "none",
        "topping_label": "Serve Pastry",
        "reward": 60,
        "patience": 65.0,
        "day_introduced": 1,
    },
}

# Day 1-5 progressive curve (full Café + Laundry + Cashier from Day 1!).
const DAY_DEFINITIONS: Array[Dictionary] = [
    {
        "day": 1,
        "title": "Day 1 — Grand Opening!",
        "duration": 180.0,
        "max_active_customers": 6,
        "arrival_min": 3.0,
        "arrival_max": 5.0,
        "allowed_services": ["coffee", "laundry", "combo"],
        "laundry_pool": ["everyday_clothes"],
        "coffee_pool": ["brewed_coffee", "milk_coffee", "ube_cake", "ensaymada", "butter_croissant"],
        "tutorial_key": "day1_laundry",
        "unlock_preview": "Day 2 adds Mocha Choco Cake & Iced Kape!",
    },
    {
        "day": 2,
        "title": "Day 2 — Café & Bakery Rush",
        "duration": 195.0,
        "max_active_customers": 7,
        "arrival_min": 2.8,
        "arrival_max": 4.5,
        "allowed_services": ["coffee", "laundry", "combo"],
        "laundry_pool": ["everyday_clothes"],
        "coffee_pool": ["brewed_coffee", "milk_coffee", "iced_coffee", "ube_cake", "choco_cake", "ensaymada", "butter_croissant"],
        "tutorial_key": "day2_coffee",
        "unlock_preview": "Day 3 brings more Laundry + Café Combos (+₱15 Bonus)!",
    },
    {
        "day": 3,
        "title": "Day 3 — Two Businesses Together",
        "duration": 210.0,
        "max_active_customers": 8,
        "arrival_min": 2.5,
        "arrival_max": 4.2,
        "allowed_services": ["combo", "laundry", "coffee"],
        "laundry_pool": ["everyday_clothes"],
        "coffee_pool": ["brewed_coffee", "milk_coffee", "iced_coffee", "ube_cake", "choco_cake", "ensaymada", "butter_croissant"],
        "tutorial_key": "day3_combo",
        "unlock_preview": "Day 4 unlocks Fluffy Towels & busy neighborhood mornings!",
    },
    {
        "day": 4,
        "title": "Day 4 — More Variety",
        "duration": 210.0,
        "max_active_customers": 9,
        "arrival_min": 2.2,
        "arrival_max": 3.8,
        "allowed_services": ["combo", "laundry", "coffee"],
        "laundry_pool": ["everyday_clothes", "towels"],
        "coffee_pool": ["brewed_coffee", "milk_coffee", "iced_coffee", "ube_cake", "choco_cake", "ensaymada", "butter_croissant"],
        "tutorial_key": "",
        "unlock_preview": "Day 5 unlocks Delicate Garments & full-house seating!",
    },
    {
        "day": 5,
        "title": "Day 5 — Full House!",
        "duration": 225.0,
        "max_active_customers": 10,
        "arrival_min": 2.0,
        "arrival_max": 3.5,
        "allowed_services": ["combo", "laundry", "coffee"],
        "laundry_pool": ["everyday_clothes", "towels", "delicate_garments"],
        "coffee_pool": ["brewed_coffee", "milk_coffee", "iced_coffee", "ube_cake", "choco_cake", "ensaymada", "butter_croissant"],
        "tutorial_key": "",
        "unlock_preview": "Great job! Keep growing Brew & Bubbles in upcoming phases.",
    },
]

static func get_day_config(day_number: int) -> Dictionary:
    var idx := clampi(day_number - 1, 0, DAY_DEFINITIONS.size() - 1)
    var cfg: Dictionary = DAY_DEFINITIONS[idx].duplicate(true)
    cfg["day"] = day_number
    return cfg
