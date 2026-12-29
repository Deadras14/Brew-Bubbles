# Sampay & Kape — Phase 2.5 Asset Usage Report

## 1. Reusable Character Cast Scenes (`scenes/characters/`)
All 7 scenes instance the 2 canonical rigged GLBs (`mannequin-man.glb`, `mannequin-woman.glb`) with zero duplicate GLB files and safe surface-0 outfit materials (`assets/materials/characters/M_Char_*.tres`):

| Scene Path | Base GLB | Outfit Material | Target Height | Role |
|---|---|---|---|---|
| `res://scenes/characters/customers/customer_variant_01.tscn` | `mannequin-man.glb` | `M_Char_Mint.tres` | `1.75 m` | Customer (Ren) |
| `res://scenes/characters/customers/customer_variant_02.tscn` | `mannequin-woman.glb` | `M_Char_Coral.tres` | `1.68 m` | Customer (Mina) |
| `res://scenes/characters/customers/customer_variant_03.tscn` | `mannequin-man.glb` | `M_Char_Mustard.tres` | `1.72 m` | Customer (Iko) |
| `res://scenes/characters/customers/customer_variant_04.tscn` | `mannequin-woman.glb` | `M_Char_Sage.tres` | `1.66 m` | Customer (Tala) |
| `res://scenes/characters/staff/barista_staff.tscn` | `mannequin-woman.glb` | `M_Char_Mint.tres` | `1.68 m` | Café Barista (Ate Joy) |
| `res://scenes/characters/staff/laundry_staff.tscn` | `mannequin-man.glb` | `M_Char_Teal.tres` | `1.75 m` | Laundry Staff (Kuya Ben) |
| `res://scenes/characters/staff/shop_helper.tscn` | `mannequin-woman.glb` | `M_Char_Cream.tres` | `1.69 m` | Player Helper (Ate Mia) |

## 2. UI Icon & Panel Assets (`assets/ui/`)
- **Icons (`assets/ui/icons/`):** 24 original PNG icons imported cleanly (`clock.png`, `coin.png`, `star.png`, `goals.png`, `settings.png`, `supplies.png`, `staff.png`, `journal.png`, `boost.png`, `equipment.png`, `laundry_basket.png`, `washer.png`, `iron.png`, `folded_towel.png`, `parcel.png`, `coffee.png`, `open_shop.png`, `close_shop.png`, `order.png`, `customer.png`, `decor.png`, `heart.png`, `weather.png`, `back.png`).
  - *Honest note:* The project's `assets/ui/icons/` folder contains PNG icons (not SVG files); all 24 PNGs are imported and used directly without missing references.
- **Panels & Buttons (`assets/ui/panels/`):** `panel_cream.png`, `panel_shop_name.png`, `panel_bottom_action_bar.png`, `panel_order_card.png`, `button_green.png`, `button_plum.png`, `button_teal.png`, `button_mint.png`.

## 3. Licence Status
- `Archive(3)` 3D character models (`mannequin-man.glb`, `mannequin-woman.glb`): **`NOT VERIFIED`** — confirm commercial-use rights before shipping.
- Original starter pack UI PNGs & procedural audio: created for this project.
