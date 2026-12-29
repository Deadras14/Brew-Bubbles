# Phase 0 — Archive(3) Asset Audit & Licence Status (`Sampay & Kape`)

**Engine:** Godot `4.8.stable.official.6b1d9928d`  
**Source:** 37 loose GLBs extracted from `Archive(3).zip` into `res://assets/`, organized into `res://assets/models/{characters,cafe,laundry,environment,unclassified}/`.  
**Machine-readable manifest:** `res://docs/ASSET_MANIFEST.json`

## 1. Deduplication Summary
- **Total source GLBs:** `37`
- **Unique canonical GLBs kept:** `30` (all `30/30` imported cleanly in Godot 4.8 with `INSPECTION_FAILED=0`)
- **Byte-identical duplicates removed:** `7`
  - `mannequin-man (1..5).glb` (5 exact SHA-256 copies of `mannequin-man.glb`, `489823cc4c25...`)
  - `mannequin-woman (1..2).glb` (2 exact SHA-256 copies of `mannequin-woman.glb`, `bbce7cbd0cb5...`)

## 2. Rigged & Animated Characters (Verified in Godot 4.8)

| File | Path | Height | Skeleton | Clips | Status |
|---|---|---|---|---|---|
| `mannequin-man.glb` | `res://assets/models/characters/mannequin-man.glb` | 1.79 m | Yes (`Skeleton3D`) | 36 | **Used** (Staff & Customers; cozy clips only: `Idle`, `Walk`, `Wave`, `Sitting Idle`, `Pick Up`, `Thinking`, `Shrug`; combat/death clips excluded) |
| `mannequin-woman.glb` | `res://assets/models/characters/mannequin-woman.glb` | 1.69 m | Yes (`Skeleton3D`) | 36 | **Used** (PlayerHelper, Staff & Customers; cozy clips only) |

## 3. Café Assets (`res://assets/models/cafe/`, 11 GLBs — All Used)
- **In main open-plan shop (10):** `cafe-counter.glb`, `cake-display-case.glb`, `espresso-machine.glb`, `coffee-grinder.glb`, `coffee-cups.glb`, `barista-tools.glb`, `pour-over-set.glb`, `pastries.glb`, `menu-board.glb`, `bistro-table-set.glb`.
- **In storefront preview (1):** `sidewalk-sign.glb`.

## 4. Laundry Assets (`res://assets/models/laundry/`, 13 GLBs — All Used)
- **In main open-plan shop (13):** `coin-washer-row.glb` (×2), `washer-dryer-stack.glb` (×2), `top-load-washing-machine.glb`, `laundry-supply-shelf.glb`, `soap-vending-box.glb`, `three-bag-laundry-sorter.glb`, `rolling-rail-of-bagged-shirts.glb`, `laundry-folding-counter.glb`, `laundry-baskets.glb`, `laundry-drop-off-counter.glb`, `ironing-board-with-iron.glb`, `wire-laundry-cart-with-rail.glb`, `accordion-wall-drying-rack.glb`.

## 5. Environment & Unclassified Assets (Retained, Not Placed in Mobile Interior)

| File | Path | Dimensions | Vertices | Clips | Reason Not Placed Yet |
|---|---|---|---|---|---|
| `village-bakery.glb` | `res://assets/models/environment/village-bakery.glb` | 7.77×3.03×5.47 m | 293,201 (45 meshes, 142 mats) | 7 | Very high vertex/material count for mid-range mobile; retained for future optimization/storefront study |
| `rhuf7ozl.glb` | `res://assets/models/unclassified/rhuf7ozl.glb` | 0.66×1.60×0.58 m | 319,345 | 0 | Extremely high-poly unclassified single mesh; must be decimated before mobile use |
| `0d5pz78p.glb` | `res://assets/models/unclassified/0d5pz78p.glb` | 0.37×1.10×0.30 m | 22,199 | 0 | Unclassified single mesh (`input`); retained for visual identification |
| `5xn7g783.glb` | `res://assets/models/unclassified/5xn7g783.glb` | 0.75×1.20×0.47 m | 22,443 | 0 | Unclassified single mesh (`input`); retained for visual identification |

## 6. Licence Verification Status
- **Status:** **`NOT VERIFIED`**
- `Archive(3).zip` did not include licence documents, attribution files, source URLs, or purchase receipts. **Do not treat these 30 GLBs as cleared for commercial release** until their original source and commercial-use licence are confirmed.
