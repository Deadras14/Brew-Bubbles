extends Node

## Authoritative single-source-of-truth state for Sampay & Kape (Autoload: GameState).
## Tracks day, clock, shop open/close state, currency, shop name, tutorials, and duplicate-reward guards.
## Settings (audio/vibration/comfort) live separately in SettingsManager.

signal coins_changed(new_amount: int, delta: int)
signal day_changed(new_day: int)
signal time_changed(in_game_minutes: int)
signal shop_open_state_changed(is_open: bool)
signal shop_name_changed(new_name: String)
signal pause_state_changed(is_paused: bool)
signal progression_changed()
signal tutorial_completed(tutorial_key: String)
signal supplies_changed(supply_id: String, new_amount: int)

const STARTING_MINUTES: int = 480 # 8:00 AM
const STARTING_SUPPLIES: Dictionary = {
    "detergent": 12,
    "coffee_beans": 18,
    "milk": 12,
    "ice": 12,
}
const SUPPLY_PACKS: Dictionary = {
    "detergent": {"quantity": 5, "price": 8, "label": "Detergent"},
    "coffee_beans": {"quantity": 10, "price": 12, "label": "Coffee Beans"},
    "milk": {"quantity": 5, "price": 6, "label": "Milk"},
    "ice": {"quantity": 5, "price": 4, "label": "Ice"},
}

var current_day: int = 1
var in_game_minutes: int = STARTING_MINUTES
var shop_is_open: bool = false
var game_paused: bool = false
var coins: int = GameBalance.STARTING_COINS
var shop_name: String = GameBalance.DEFAULT_SHOP_NAME
var tutorials_completed: Dictionary = {}
var completed_days_history: Array[Dictionary] = []
var unlocked_features: PackedStringArray = PackedStringArray(["laundry_basic"])
var purchased_upgrades: Dictionary = {}
var community_data: Dictionary = {}
var service_streak: int = 0
var supplies_inventory: Dictionary = STARTING_SUPPLIES.duplicate(true)

# Current day live summary counters (runtime only; reset at start of each day).
var day_laundry_completed: int = 0
var day_coffee_completed: int = 0
var day_combo_customers: int = 0
var day_combo_bonuses_earned: int = 0
var day_gross_earnings: int = 0
var day_supply_expenses: int = 0
var day_cancelled_orders: int = 0

# Ledger guards preventing duplicate payment for the same order or combo.
var _paid_order_ids: Dictionary = {}
var _paid_combo_groups: Dictionary = {}

func reset_to_defaults() -> void:
    current_day = 1
    in_game_minutes = STARTING_MINUTES
    shop_is_open = false
    game_paused = false
    coins = GameBalance.STARTING_COINS
    shop_name = GameBalance.DEFAULT_SHOP_NAME
    tutorials_completed.clear()
    completed_days_history.clear()
    unlocked_features = PackedStringArray(["laundry_basic"])
    purchased_upgrades.clear()
    community_data.clear()
    service_streak = 0
    supplies_inventory = STARTING_SUPPLIES.duplicate(true)
    for supply_id in supplies_inventory:
        supplies_changed.emit(str(supply_id), int(supplies_inventory[supply_id]))
    reset_day_stats()
    coins_changed.emit(coins, 0)
    day_changed.emit(current_day)
    time_changed.emit(in_game_minutes)
    shop_open_state_changed.emit(shop_is_open)
    shop_name_changed.emit(shop_name)
    progression_changed.emit()

func reset_day_stats() -> void:
    day_laundry_completed = 0
    day_coffee_completed = 0
    day_combo_customers = 0
    day_combo_bonuses_earned = 0
    day_gross_earnings = 0
    day_supply_expenses = 0
    day_cancelled_orders = 0
    _paid_order_ids.clear()
    _paid_combo_groups.clear()

func open_shop() -> void:
    if shop_is_open:
        return
    shop_is_open = true
    shop_open_state_changed.emit(true)

func close_shop() -> void:
    if not shop_is_open:
        return
    shop_is_open = false
    shop_open_state_changed.emit(false)

func set_paused(paused: bool) -> void:
    if game_paused == paused:
        return
    game_paused = paused
    pause_state_changed.emit(paused)

func set_shop_name(new_name: String) -> bool:
    var trimmed := new_name.strip_edges()
    if trimmed.is_empty():
        return false
    shop_name = trimmed
    shop_name_changed.emit(shop_name)
    return true

func set_in_game_minutes(minutes_value: int) -> void:
    var clamped := clampi(minutes_value, 0, 1439)
    if in_game_minutes == clamped:
        return
    in_game_minutes = clamped
    time_changed.emit(in_game_minutes)

func add_coins(amount: int) -> bool:
    if amount <= 0:
        return false
    coins += amount
    coins_changed.emit(coins, amount)
    return true

func has_upgrade(upgrade_id: String) -> bool:
    return bool(purchased_upgrades.get(upgrade_id, false))

func purchase_upgrade(upgrade_id: String, cost: int) -> bool:
    if upgrade_id.is_empty() or cost <= 0 or has_upgrade(upgrade_id):
        return false
    if not spend_coins(cost):
        return false
    purchased_upgrades[upgrade_id] = true
    progression_changed.emit()
    return true

func spend_coins(amount: int) -> bool:
    if amount <= 0 or amount > coins:
        return false
    coins -= amount
    coins_changed.emit(coins, -amount)
    return true

func award_order_payment(order_id: String, service_type: String, amount: int) -> bool:
    if order_id.is_empty() or amount <= 0:
        return false
    if _paid_order_ids.has(order_id):
        return false # Duplicate payment blocked.
    _paid_order_ids[order_id] = true
    coins += amount
    day_gross_earnings += amount
    if service_type == "laundry":
        day_laundry_completed += 1
    elif service_type == "coffee":
        day_coffee_completed += 1
    coins_changed.emit(coins, amount)
    return true

func award_combo_bonus(combo_group_id: String, bonus_amount: int) -> bool:
    if combo_group_id.is_empty() or bonus_amount <= 0:
        return false
    if _paid_combo_groups.has(combo_group_id):
        return false # Duplicate combo bonus blocked.
    _paid_combo_groups[combo_group_id] = true
    coins += bonus_amount
    day_combo_customers += 1
    day_combo_bonuses_earned += bonus_amount
    day_gross_earnings += bonus_amount
    coins_changed.emit(coins, bonus_amount)
    return true

func get_supply_count(supply_id: String) -> int:
    return maxi(0, int(supplies_inventory.get(supply_id, 0)))


func consume_supply(supply_id: String, quantity: int = 1) -> bool:
    if quantity <= 0 or not supplies_inventory.has(supply_id):
        return false
    var current := get_supply_count(supply_id)
    if current < quantity:
        return false
    var remaining := current - quantity
    supplies_inventory[supply_id] = remaining
    supplies_changed.emit(supply_id, remaining)
    return true


func buy_supply_pack(supply_id: String) -> bool:
    if not SUPPLY_PACKS.has(supply_id):
        return false
    var pack: Dictionary = SUPPLY_PACKS[supply_id]
    var quantity := int(pack.get("quantity", 0))
    var price := int(pack.get("price", 0))
    if quantity <= 0 or price <= 0:
        return false
    if not spend_coins(price):
        return false
    var new_amount := get_supply_count(supply_id) + quantity
    supplies_inventory[supply_id] = new_amount
    day_supply_expenses += price
    supplies_changed.emit(supply_id, new_amount)
    progression_changed.emit()
    return true


func record_cancelled_order() -> void:
    day_cancelled_orders += 1

func mark_tutorial_completed(tutorial_key: String) -> void:
    if tutorial_key.is_empty():
        return
    if not tutorials_completed.get(tutorial_key, false):
        tutorials_completed[tutorial_key] = true
        tutorial_completed.emit(tutorial_key)
        progression_changed.emit()

func is_tutorial_completed(tutorial_key: String) -> bool:
    return bool(tutorials_completed.get(tutorial_key, false))

func build_day_summary() -> Dictionary:
    var cfg := GameBalance.get_day_config(current_day)
    return {
        "day": current_day,
        "laundry_completed": day_laundry_completed,
        "coffee_completed": day_coffee_completed,
        "combo_customers": day_combo_customers,
        "combo_bonuses": day_combo_bonuses_earned,
        "gross_earnings": day_gross_earnings,
        "supply_expenses": day_supply_expenses,
        "cancelled_orders": day_cancelled_orders,
        "net_earned": day_gross_earnings - day_supply_expenses,
        "total_coins": coins,
        "unlock_preview": cfg.get("unlock_preview", ""),
    }

func advance_to_next_day() -> void:
    completed_days_history.append(build_day_summary())
    current_day += 1
    in_game_minutes = STARTING_MINUTES
    shop_is_open = false
    reset_day_stats()
    day_changed.emit(current_day)
    time_changed.emit(in_game_minutes)
    shop_open_state_changed.emit(false)
    progression_changed.emit()

func to_save_dict() -> Dictionary:
    return {
        "current_day": current_day,
        "coins": coins,
        "shop_name": shop_name,
        "unlocked_features": Array(unlocked_features),
        "purchased_upgrades": purchased_upgrades.duplicate(true),
        "tutorials_completed": tutorials_completed.duplicate(true),
        "completed_days_history": completed_days_history.duplicate(true),
        "community_data": community_data.duplicate(true),
        "supplies_inventory": supplies_inventory.duplicate(true),
        "day_supply_expenses": day_supply_expenses,
        "day_laundry_completed": day_laundry_completed,
        "day_coffee_completed": day_coffee_completed,
        "day_combo_customers": day_combo_customers,
        "day_combo_bonuses_earned": day_combo_bonuses_earned,
        "day_gross_earnings": day_gross_earnings,
        "day_cancelled_orders": day_cancelled_orders,
    }

func from_save_dict(data: Dictionary) -> void:
    current_day = maxi(1, int(data.get("current_day", 1)))
    coins = maxi(0, int(data.get("coins", GameBalance.STARTING_COINS)))
    var raw_name: Variant = data.get("shop_name", GameBalance.DEFAULT_SHOP_NAME)
    shop_name = str(raw_name).strip_edges() if raw_name is String and not str(raw_name).strip_edges().is_empty() else GameBalance.DEFAULT_SHOP_NAME
    var feats: Variant = data.get("unlocked_features", ["laundry_basic"])
    if feats is Array:
        unlocked_features = PackedStringArray(feats)
    else:
        unlocked_features = PackedStringArray(["laundry_basic"])
    var upg: Variant = data.get("purchased_upgrades", {})
    purchased_upgrades = (upg as Dictionary).duplicate(true) if upg is Dictionary else {}
    var tut: Variant = data.get("tutorials_completed", {})
    tutorials_completed = tut.duplicate(true) if tut is Dictionary else {}
    completed_days_history.clear()
    var hist: Variant = data.get("completed_days_history", [])
    if hist is Array:
        for item in hist:
            if item is Dictionary:
                completed_days_history.append(item.duplicate(true))
    var comm: Variant = data.get("community_data", {})
    community_data = (comm as Dictionary).duplicate(true) if comm is Dictionary else {}
    supplies_inventory = STARTING_SUPPLIES.duplicate(true)
    var saved_supplies: Variant = data.get("supplies_inventory", {})
    if saved_supplies is Dictionary:
        for supply_id in STARTING_SUPPLIES:
            var raw_amount: Variant = saved_supplies.get(supply_id, STARTING_SUPPLIES[supply_id])
            if raw_amount is int or raw_amount is float:
                supplies_inventory[supply_id] = maxi(0, int(raw_amount))
    in_game_minutes = STARTING_MINUTES
    shop_is_open = false
    reset_day_stats()
    day_laundry_completed = maxi(0, int(data.get("day_laundry_completed", 0)))
    day_coffee_completed = maxi(0, int(data.get("day_coffee_completed", 0)))
    day_combo_customers = maxi(0, int(data.get("day_combo_customers", 0)))
    day_combo_bonuses_earned = maxi(0, int(data.get("day_combo_bonuses_earned", 0)))
    day_gross_earnings = maxi(0, int(data.get("day_gross_earnings", 0)))
    day_supply_expenses = maxi(0, int(data.get("day_supply_expenses", 0)))
    day_cancelled_orders = maxi(0, int(data.get("day_cancelled_orders", 0)))
    for supply_id in supplies_inventory:
        supplies_changed.emit(str(supply_id), int(supplies_inventory[supply_id]))
    coins_changed.emit(coins, 0)
    day_changed.emit(current_day)
    shop_name_changed.emit(shop_name)
    progression_changed.emit()
