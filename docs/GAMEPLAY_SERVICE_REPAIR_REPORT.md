# Café & Laundry Gameplay Repair Report

## Existing systems inspected
- `OrderData`
- `OrderManager`
- `GameState`
- `GameBalance`
- `StationActionPanel`
- `OrderBoard`
- `CustomerActor`
- `CustomerVisitManager`
- `ShopNavigation`
- `DayController`
- `DayResultsScreen`

## Changes made
- Bottom action shortcuts are now connected to the main scene's helper navigation/active-order selection handler.
- Service buttons validate the current order, require the shop to be open, require a valid station mapping, and require the helper to be within 2.65 m of the relevant stand position before the action is executed.
- Laundry station mapping now routes receive/wash/dry to washer row, fold to central folding and handover to drop-off/handover.
- The folding progress action is timer-driven; the user-facing instant finish-fold action was removed.
- Coffee topping UI shows only the exact topping expected by the recipe.
- Supplies screen exposes detergent, beans, milk and ice quantities and purchase packs.
- GameState stores supply quantities and daily restock expense; purchase spends S-Coins and emits inventory updates.
- Laundry/coffee order processing consumes the corresponding supplies through existing OrderManager actions.
- Order-driven customers do not time out due to the generic visit patience timer while their active service is being resolved.
- End-of-day cleanup cancels remaining active orders, releases station reservations through OrderManager and reports cancelled order count.
- Day result string now includes supply restock costs and has matching format arguments.
- Scene boot no longer resets the current day's saved summary counters.
- Top-right star/level placeholder no longer displays the day number as though it were a shop level.

## Existing service loop represented by source
Laundry: accept -> reserve washer/consume detergent -> timed wash -> reserve dryer -> timed dry -> timed fold -> handover -> one payment.
Coffee: accept -> reserve espresso/consume beans -> timed brew -> consume required milk/ice where needed -> handover -> one payment.
Combined customers use linked orders and combo reward protection in GameState.

## Boundaries / not verified
This was a source-level repair and wiring pass. The full loops have not been executed in Godot in this environment. No claim is made that customer routing, scene signals, station reservations or device controls pass runtime.
