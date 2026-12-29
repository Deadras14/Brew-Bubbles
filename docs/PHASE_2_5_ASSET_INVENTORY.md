# Phase 2.5 — Asset Inventory (`Sampay & Kape`)

Generated from live Godot `4.8.stable` import verification of `res://assets/`.

## 1. Characters (`res://assets/models/characters/`) — 12 GLBs

> **Important:** All 12 character GLBs are **static, unrigged mesh models**. None have a skeleton, skin weights, or animation clips. An optional root-level idle bob (`enable_idle_bob`) is provided on `CharacterActor` and can be disabled per instance.

| Source Filename | Destination Path | Type | Intended Use | Rig/Anim Status | Import Status | Limitations |
|---|---|---|---|---|---|---|
| `customer_mina.glb` | `res://assets/models/characters/customer_mina.glb` | GLB (26 meshes) | Customer variant (Mina) | Static, unrigged | Imported OK | No skeleton/clips |
| `customer_ren.glb` | `res://assets/models/characters/customer_ren.glb` | GLB (20 meshes) | Customer variant (Ren) | Static, unrigged | Imported OK | No skeleton/clips |
| `customer_lola.glb` | `res://assets/models/characters/customer_lola.glb` | GLB (23 meshes) | Customer variant (Lola Nena) | Static, unrigged | Imported OK | No skeleton/clips |
| `customer_tala.glb` | `res://assets/models/characters/customer_tala.glb` | GLB (22 meshes) | Customer variant (Tala) | Static, unrigged | Imported OK | No skeleton/clips |
| `customer_jules.glb` | `res://assets/models/characters/customer_jules.glb` | GLB (34 meshes) | Customer variant (Jules) | Static, unrigged | Imported OK | No skeleton/clips |
| `customer_iko.glb` | `res://assets/models/characters/customer_iko.glb` | GLB (22 meshes) | Customer variant (Iko) | Static, unrigged | Imported OK | No skeleton/clips |
| `customer_child.glb` | `res://assets/models/characters/customer_child.glb` | GLB (26 meshes) | Child customer variant (Bimbi) | Static, unrigged | Imported OK | Scaled to 1.38 m; no skeleton/clips |
| `staff_barista.glb` | `res://assets/models/characters/staff_barista.glb` | GLB (30 meshes) | Barista staff (Ate Mia) | Static, unrigged | Imported OK | No skeleton/clips |
| `staff_laundry.glb` | `res://assets/models/characters/staff_laundry.glb` | GLB (39 meshes) | Laundry staff (Kuya Ben) | Static, unrigged | Imported OK | No skeleton/clips |
| `staff_manager.glb` | `res://assets/models/characters/staff_manager.glb` | GLB (26 meshes) | Manager staff (Tita Rose) | Static, unrigged | Imported OK | No skeleton/clips |
| `customer_chibi_static.glb` | `res://assets/models/characters/customer_chibi_static.glb` | GLB (9 meshes) | Legacy static customer stand-in | Static, unrigged | Imported OK | Preserved in pack; superseded by named variants |
| `staff_chibi_static.glb` | `res://assets/models/characters/staff_chibi_static.glb` | GLB (9 meshes) | Legacy static staff stand-in | Static, unrigged | Imported OK | Preserved in pack; superseded by named variants |

## 2. Shop Architecture (`res://assets/models/shop/`) — 5 GLBs

| File | Meshes | Intended Use | Import Status |
|---|---|---|---|
| `interior_floor_panel.glb` | 1 | Tiled warm timber floor (`4×4 m`, offset `Y = -0.06` so floor surface is `Y = 0`) | Imported OK |
| `mint_wall_panel.glb` | 1 | Pastel mint/cream wall panels (`4×2.7 m`) | Imported OK |
| `arched_doorway.glb` | 3 | Shop entrance arch | Imported OK |
| `shop_wall_sign.glb` | 2 | Mounted interior/exterior wall sign | Imported OK |
| `festive_garland.glb` | 10 | Decorative wall bunting | Imported OK |

## 3. Furniture & Props (`res://assets/models/props/` & `extra/`) — 21 GLBs

- **Core props (13):** `washer_mint.glb`, `washer_sage.glb`, `dryer_coral.glb`, `central_folding_table.glb`, `folding_station.glb`, `coffee_service_counter.glb`, `espresso_machine.glb`, `cafe_table.glb`, `cafe_chair.glb`, `detergent_wall_shelf.glb`, `clothes_rack.glb`, `laundry_basket.glb`, `potted_plant.glb` — all **Imported OK**.
- **Extra props (8):** `takeaway_coffee_cup.glb`, `folded_towel_stack.glb`, `detergent_bottle.glb`, `customer_order_basket.glb`, `ironing_board.glb`, `steam_iron.glb`, `coin_pile.glb`, `customer_handbag.glb` — all **Imported OK**.

## 4. UI Assets (`res://assets/ui/`) — 33 PNGs

- **Icons (`res://assets/ui/icons/`, 24 × `256×256` PNG):** `back`, `boost`, `clock`, `close_shop`, `coffee`, `coin`, `customer`, `decor`, `equipment`, `folded_towel`, `goals`, `heart`, `iron`, `journal`, `laundry_basket`, `open_shop`, `order`, `parcel`, `settings`, `staff`, `star`, `supplies`, `washer`, `weather` — all **Imported OK**.
- **Panels & Buttons (`res://assets/ui/panels/`, 8 PNGs):** `panel_cream` (`1200×220`), `panel_shop_name` (`800×170`), `panel_bottom_action_bar` (`1100×230`), `panel_order_card` (`600×190`), `button_green`, `button_mint`, `button_plum`, `button_teal` (`600×180`) — all **Imported OK**.
- **Reference Mockup (`res://assets/ui/mockups/`):** `HUD_layout_guide.png` (`1600×900`) — **Imported OK**.
- **Material Palette (`res://assets/materials/`):** `palette.png` — **Imported OK**.

## 5. Missing / Failed Assets

- **Failed imports:** `0` (38/38 GLBs and 33/33 UI PNGs imported cleanly).
- **Note on earlier starter pack:** The workspace `assets/` folder now contains the Image 2 + Character/UI pack (38 GLBs, 33 UI PNGs). Earlier starter-only files (`two_zone_shop_shell.glb`, `storefront_facade.glb`) are no longer present in `assets/models/`; both `main.gd` and `storefront_preview.gd` were updated to use the current modular `shop/` and `props/` GLBs with zero broken paths.
