# Phase 4 — Balance Table (`Sampay & Kape`)

All gameplay values are centralized in `res://scripts/data/game_balance.gd` (`GameBalance`).

## 1. Laundry & Coffee Service Catalog

| Service / Order Type | Category | Processing Steps | Processing Duration | Reward (S-Coins) | Patience Allowance | Combo Contribution | Day Introduced | Rationale |
|---|---|---|---|---|---|---|---|---|
| `everyday_clothes` (Everyday Clothes) | Laundry | Accept → Wash → Dry → Fold → Return | 4.5 s wash + 4.0 s dry + 1.8 s fold = 10.3 s | 30 | 75 s | Eligible (`+15` with Coffee) | Day 1 | Forgiving starter service teaching the full laundry chain |
| `towels` (Fluffy Towels) | Laundry | Accept → Wash → Dry → Fold → Return | 5.5 s wash + 5.0 s dry + 2.0 s fold = 12.5 s | 38 | 80 s | Eligible (`+15` with Coffee) | Day 4 | Higher reward and slightly longer cycles to create machine planning |
| `delicate_garments` (Delicate Garments) | Laundry | Accept → Wash → Dry → Fold → Return | 6.0 s wash + 4.5 s dry + 2.2 s fold = 12.7 s | 45 | 85 s | Eligible (`+15` with Coffee) | Day 5 | Premium laundry item for Day 5 prioritization |
| `brewed_coffee` (Kapeng Barako) | Coffee | Accept → Brew → Serve | 3.0 s brew | 20 | 55 s | Eligible (`+15` with Laundry) | Day 2 | Simple 1-step drink introducing the espresso station |
| `milk_coffee` (Creamy Milk Kape) | Coffee | Accept → Brew → Add Milk → Serve | 3.2 s brew + 1 tap | 26 | 60 s | Eligible (`+15` with Laundry) | Day 2 | Introduces validated topping/milk step with gentle correction |
| `iced_coffee` (Iced Kape) | Coffee | Accept → Brew → Add Ice → Serve | 3.5 s brew + 1 tap | 30 | 60 s | Eligible (`+15` with Laundry) | Day 4 | Adds choice between Milk and Ice toppings |
| **Laundry + Kape Combo Bonus** | Bonus | Complete both linked services for same customer | — | +15 | — | Awarded once per linked pair | Day 3 | Rewards "Kape habang antay" without making it mandatory |

## 2. Day 1–5 Progression & Capacity

| Day | Title | Duration | Max Active Customers | Arrival Interval | Allowed Services | Tutorial |
|---|---|---|---|---|---|---|
| Day 1 | Learn Laundry | 180 s (3.0 min) | 2 | 8.0–12.0 s | Laundry (`everyday_clothes`) | `day1_laundry` |
| Day 2 | Introduce Kape | 195 s (3.25 min) | 2 | 7.5–11.0 s | Coffee (`brewed`, `milk`) + Laundry | `day2_coffee` |
| Day 3 | Two Businesses Together | 210 s (3.5 min) | 3 | 7.0–10.5 s | Combo + Laundry + Coffee | `day3_combo` |
| Day 4 | More Variety | 210 s (3.5 min) | 4 | 6.5–9.5 s | Combo + Laundry (`+towels`) + Coffee (`+iced`) | None |
| Day 5 | First Busy Day | 225 s (3.75 min) | 5 | 5.5–8.5 s | Combo + All 3 Laundry + All 3 Coffee | None |

**Station Capacity:** 4 Washers, 2 Dryers, 2 Folding Stations, 1 Espresso Machine, Max 4 Active Orders. Starting balance: `250 S-Coins`.  
*Note: Values are initial playtest baselines and should be tuned further after live touch playtesting on target Android/iOS hardware.*
