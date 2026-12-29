# Sampay & Kape — Phase 3 Navigation & Open-Plan Flow Layout

## 1. Continuous Open-Plan Walkable Floor (`ShopNavigation`)
- **Floor bounds:** `15.5 m × 9.5 m` (`x ∈ [-7.75, 7.75]`, `z ∈ [-4.40, 5.10]`) covering **both** the Café and Laundry zones as ONE continuous `NavigationMesh` (`53` baked polygons, `cell_size = 0.20`, `cell_height = 0.10`, `agent_radius = 0.40`, `agent_height = 1.70`).
- **Synchronized physics & NavMesh obstacles:** 9 `FURNITURE_OBSTACLES` (`Obs_BackMachines`, `Obs_DetergentShelf`, `Obs_ClothesRack`, `Obs_CentralTable`, `Obs_CoffeeCounter`, `Obs_CafeTable`, `Obs_FoldingStation`, `Obs_IroningBoard`, `Obs_LaundryBasket`) plus 4 outer boundary walls (`Wall_Back`, `Wall_Front`, `Wall_Left`, `Wall_Right`).

## 2. Station Interaction Markers (`PlayerHelper` Touch-to-Move)
| Station ID | Label | Stand Position | Look Target |
|---|---|---|---|
| `coffee_counter` | Coffee Counter | `(-4.20, 0.0, 1.50)` | `(-4.20, 0.8, 2.55)` |
| `washers_row` | Washers & Dryers | `(0.00, 0.0, -2.25)` | `(0.00, 0.8, -3.65)` |
| `central_folding` | Central Folding Table | `(0.00, 0.0, -1.25)` | `(0.00, 0.8, 0.10)` |
| `right_folding` | Drop-off & Folding | `(4.35, 0.0, 1.40)` | `(4.35, 0.8, 2.55)` |
| `ironing_board` | Ironing Board | `(5.25, 0.0, 0.15)` | `(6.20, 0.7, 0.15)` |

## 3. Customer Entrance, Queue & Café Seating Slots (`CustomerVisitManager`)
- **Shared Entrance / Exit:** `(-7.15, 0.0, 0.65)` (inside the arched left doorway).
- **4 Exclusive Queue Slots:** `(-4.20, 0.0, 3.65)`, `(-3.15, 0.0, 4.10)`, `(-2.05, 0.0, 4.10)`, `(-0.95, 0.0, 4.10)` (minimum separation `>= 1.05 m`).
- **2 Exclusive Café Chair Seats + 2 Open Waiting Spots:** `(-7.05, 0.0, -0.95)` & `(-5.25, 0.0, -0.95)` (seated with `Sitting Idle`), plus `(-2.55, 0.0, 0.25)` & `(2.60, 0.0, -0.35)` (standing fallback when café chairs are occupied).
