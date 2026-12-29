class_name OrderData
extends RefCounted

## Explicit data model for a single Laundry or Coffee order in Sampay & Kape.
## Combined customers hold two linked OrderData instances sharing the same combo_group_id.

enum ServiceType {
    LAUNDRY,
    COFFEE,
}

enum OrderState {
    NEW,
    ACCEPTED,
    WAITING_FOR_STATION,
    IN_PROGRESS,
    READY_FOR_HANDOVER,
    SERVED,
    CANCELLED,
    EXPIRED,
}

enum LaundryStep {
    RECEIVE,
    WASH,
    DRY,
    FOLD,
    HANDOVER,
}

enum CoffeeStep {
    RECEIVE,
    BREW,
    ADD_TOPPING,
    HANDOVER,
}

var order_id: String = ""
var customer_id: String = ""
var customer_name: String = ""
var customer_ref: CustomerActor = null
var combo_group_id: String = ""
var is_part_of_combo: bool = false

var service_type: ServiceType = ServiceType.LAUNDRY
var state: OrderState = OrderState.NEW
var laundry_step: LaundryStep = LaundryStep.RECEIVE
var coffee_step: CoffeeStep = CoffeeStep.RECEIVE

var catalog_id: String = ""
var display_title: String = ""
var required_topping: String = "none" # "none", "milk", "ice"
var topping_label: String = ""

var assigned_station_id: String = ""
var step_remaining_time: float = 0.0
var step_total_time: float = 0.0
var step_timer_finished: bool = false

var quoted_reward: int = 0
var final_reward: int = 0
var reward_paid: bool = false

var patience_remaining: float = 60.0
var max_patience: float = 60.0
var patience_warning_emitted: bool = false

var created_timestamp: float = 0.0
var completed_timestamp: float = 0.0

func is_terminal() -> bool:
    return state == OrderState.SERVED or state == OrderState.CANCELLED or state == OrderState.EXPIRED

func is_active() -> bool:
    return not is_terminal()

func get_service_key() -> String:
    return "laundry" if service_type == ServiceType.LAUNDRY else "coffee"

func get_step_label() -> String:
    if state == OrderState.SERVED:
        return "Served"
    if state == OrderState.CANCELLED:
        return "Cancelled"
    if state == OrderState.EXPIRED:
        return "Expired"
    if state == OrderState.NEW:
        return "New Order — Tap to Accept"

    if service_type == ServiceType.LAUNDRY:
        match laundry_step:
            LaundryStep.RECEIVE:
                return "Assign to Washer"
            LaundryStep.WASH:
                return "Move to Dryer" if step_timer_finished else ("Washing... %.0fs" % ceilf(step_remaining_time))
            LaundryStep.DRY:
                return "Move to Folding" if step_timer_finished else ("Drying... %.0fs" % ceilf(step_remaining_time))
            LaundryStep.FOLD:
                return "Ready to Return!" if state == OrderState.READY_FOR_HANDOVER else ("Folding... %.0fs" % ceilf(step_remaining_time))
            LaundryStep.HANDOVER:
                return "Ready to Return!"
    else:
        match coffee_step:
            CoffeeStep.RECEIVE:
                return "Start Brewing"
            CoffeeStep.BREW:
                if step_timer_finished:
                    return topping_label if required_topping != "none" else "Ready to Serve!"
                return "Brewing... %.0fs" % ceilf(step_remaining_time)
            CoffeeStep.ADD_TOPPING:
                return topping_label
            CoffeeStep.HANDOVER:
                return "Ready to Serve!"
    return ""

func get_required_station_zone() -> String:
    # A new laundry order is first accepted at the laundry drop-off counter.
    # Once accepted, its next action is at the washer row. This keeps the
    # helper from trying to start a machine while still standing at reception.
    if service_type == ServiceType.LAUNDRY:
        if state == OrderState.NEW or state == OrderState.READY_FOR_HANDOVER:
            return "right_folding"
        match laundry_step:
            LaundryStep.RECEIVE, LaundryStep.WASH, LaundryStep.DRY:
                return "washers_row"
            LaundryStep.FOLD:
                return "central_folding"
            LaundryStep.HANDOVER:
                return "right_folding"
    return "coffee_counter"

func get_progress_ratio() -> float:
    if step_total_time <= 0.001:
        return 1.0 if state == OrderState.READY_FOR_HANDOVER or state == OrderState.SERVED else 0.0
    return clampf(1.0 - (step_remaining_time / step_total_time), 0.0, 1.0)
