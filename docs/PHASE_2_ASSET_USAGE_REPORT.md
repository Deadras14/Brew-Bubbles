# Sampay & Kape — Phase 2 Asset Usage Report

All 30 unique GLBs from `Archive(3)` plus the original modular shell/prop assets are preserved under `res://assets/models/`. Licence documentation was **not** included in `Archive(3)`, so all Archive(3) assets remain marked **`NOT VERIFIED`** for commercial release.

| Filename | Role | Scene Used | Import Path | Optimization / Shadow Casting | Licence Status |
|---|---|---|---|---|---|
| `cafe-counter.glb` | Main café bar | `main.tscn` (`CafeCounterProp.tscn`) | `res://assets/models/cafe/cafe-counter.glb` | Instanced via prop scene; casts shadow | `NOT VERIFIED` |
| `cake-display-case.glb` | Pastry display case | `main.tscn` (`CafeZone`) | `res://assets/models/cafe/cake-display-case.glb` | Single instance; casts shadow | `NOT VERIFIED` |
| `espresso-machine.glb` | Espresso machine | `main.tscn` (`CafeZone`) | `res://assets/models/cafe/espresso-machine.glb` | Selective shadow OFF (small tabletop) | `NOT VERIFIED` |
| `coffee-grinder.glb` | Coffee grinder | `main.tscn` (`CafeZone`) | `res://assets/models/cafe/coffee-grinder.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `coffee-cups.glb` | Stacked takeaway cups | `main.tscn` (`CafeZone`) | `res://assets/models/cafe/coffee-cups.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `barista-tools.glb` | Tamper & barista tools | `main.tscn` (`CafeZone`) | `res://assets/models/cafe/barista-tools.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `pour-over-set.glb` | Pour-over kettle/dripper | `main.tscn` (`CafeZone`) | `res://assets/models/cafe/pour-over-set.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `pastries.glb` | Counter pastries | `main.tscn` (`CafeZone`) | `res://assets/models/cafe/pastries.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `menu-board.glb` | Wall café menu | `main.tscn` (`CafeZone`) | `res://assets/models/cafe/menu-board.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `bistro-table-set.glb` | Café customer seating | `main.tscn` (`BistroTableSetProp.tscn`), `storefront_preview.tscn` | `res://assets/models/cafe/bistro-table-set.glb` | Reused across interior & storefront | `NOT VERIFIED` |
| `sidewalk-sign.glb` | Exterior A-frame sign | `storefront_preview.tscn` | `res://assets/models/cafe/sidewalk-sign.glb` | Exterior sidewalk display | `NOT VERIFIED` |
| `coin-washer-row.glb` | Front-load washer bank (×2) | `main.tscn` (`WasherRowProp.tscn`) | `res://assets/models/laundry/coin-washer-row.glb` | Instanced ×2 via prop scene | `NOT VERIFIED` |
| `washer-dryer-stack.glb` | Stacked dryer/washer (×2) | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/washer-dryer-stack.glb` | Instanced ×2 | `NOT VERIFIED` |
| `top-load-washing-machine.glb` | Top-load washer | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/top-load-washing-machine.glb` | Single instance | `NOT VERIFIED` |
| `laundry-supply-shelf.glb` | Detergent & supply shelf | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/laundry-supply-shelf.glb` | Single instance | `NOT VERIFIED` |
| `soap-vending-box.glb` | Soap dispenser box | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/soap-vending-box.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `three-bag-laundry-sorter.glb` | Sorting cart | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/three-bag-laundry-sorter.glb` | Single instance | `NOT VERIFIED` |
| `rolling-rail-of-bagged-shirts.glb` | Finished garment rail | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/rolling-rail-of-bagged-shirts.glb` | Single instance | `NOT VERIFIED` |
| `laundry-folding-counter.glb` | Central folding table | `main.tscn` (`FoldingCounterProp.tscn`) | `res://assets/models/laundry/laundry-folding-counter.glb` | Instanced via prop scene | `NOT VERIFIED` |
| `laundry-baskets.glb` | Laundry baskets | `main.tscn`, `storefront_preview.tscn` | `res://assets/models/laundry/laundry-baskets.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `laundry-drop-off-counter.glb` | Front laundry drop-off | `main.tscn` (`DropOffCounterProp.tscn`) | `res://assets/models/laundry/laundry-drop-off-counter.glb` | Instanced via prop scene | `NOT VERIFIED` |
| `ironing-board-with-iron.glb` | Ironing station | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/ironing-board-with-iron.glb` | Single instance | `NOT VERIFIED` |
| `wire-laundry-cart-with-rail.glb` | Wire laundry cart | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/wire-laundry-cart-with-rail.glb` | Single instance | `NOT VERIFIED` |
| `accordion-wall-drying-rack.glb` | Wall drying rack | `main.tscn` (`LaundryZone`) | `res://assets/models/laundry/accordion-wall-drying-rack.glb` | Selective shadow OFF | `NOT VERIFIED` |
| `mannequin-man.glb` | Rigged male character (36 clips) | `main.tscn` (`MannequinMan.tscn`, staff & customers) | `res://assets/models/characters/mannequin-man.glb` | Single GLB instanced with outfit tints | `NOT VERIFIED` |
| `mannequin-woman.glb` | Rigged female character (36 clips) | `main.tscn` (`MannequinWoman.tscn`, helper, staff & customers) | `res://assets/models/characters/mannequin-woman.glb` | Single GLB instanced with outfit tints | `NOT VERIFIED` |

### Retained Unused Assets (Not Deleted)
| Filename | Path | Reason Not Placed in Main Mobile Scene |
|---|---|---|
| `village-bakery.glb` | `res://assets/models/environment/village-bakery.glb` | ~293,201 vertices; too heavy for mid-range mobile without decimation, and exterior bakery theme does not replace our custom combined Sampay & Kape façade. |
| `rhuf7ozl.glb` | `res://assets/models/unclassified/rhuf7ozl.glb` | ~319,345 vertices; unclassified high-poly model held out of mobile scenes until decimated and identified. |
| `0d5pz78p.glb` | `res://assets/models/unclassified/0d5pz78p.glb` | Unclassified; retained for user visual review before placement. |
| `5xn7g783.glb` | `res://assets/models/unclassified/5xn7g783.glb` | Unclassified; retained for user visual review before placement. |
