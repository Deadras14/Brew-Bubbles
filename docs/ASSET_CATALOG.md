# Sampay & Kape — Asset Catalogue

## 3D models (GLB)

| File | Intended use | Notes |
|---|---|---|
| `two_zone_shop_shell.glb` | Interior room shell | Two connected service zones; open front for angled camera. |
| `storefront_facade.glb` | Exterior shop façade | Original windows, awning, door and planters. |
| `shop_sign_blank.glb` | Custom shop name sign | Blank board so the player can set the shop name. |
| `washer_mint.glb` | Laundry washer | Front-loading machine with visible door and controls. |
| `washer_sage.glb` | Laundry washer variant | Palette variation. |
| `dryer_coral.glb` | Laundry dryer | Matching machine family with coral finish. |
| `folding_station.glb` | Folding table | Towels included as visual dressing. |
| `laundry_basket.glb` | Laundry basket | Basket with soft pastel finish. |
| `detergent_bottle.glb` | Supplies prop | Label is intentionally generic. |
| `drying_rack.glb` | Outdoor / indoor rack | Includes hanging clothes. |
| `hanging_laundry.glb` | Clothesline prop | Decorative line of hanging laundry. |
| `espresso_machine.glb` | Coffee station | Machine, display, knobs, spouts and hopper. |
| `cafe_counter.glb` | Café service counter | Cabinet, counter top and simple pastry display. |
| `takeaway_cup.glb` | Drink prop | Cup, lid, sleeve and handle accent. |
| `cafe_table.glb` | Café furniture | Round table. |
| `cafe_chair.glb` | Café furniture | Matching chair. |
| `service_bell.glb` | Counter prop | Bell for service feedback. |
| `potted_plant.glb` | Décor | Original potted leafy plant. |
| `wall_supply_shelf.glb` | Laundry supplies shelf | Shelf with pastel bottle props. |
| `chibi_customer_placeholder.glb` | Character scale reference | Static, unrigged; not ready for skeletal animation. |
| `chibi_barista_placeholder.glb` | Staff scale reference | Static, unrigged; not ready for skeletal animation. |

## UI icons (PNG)

`icon_washer`, `icon_coffee`, `icon_basket`, `icon_hanger`, `icon_towel`, `icon_coin`, `icon_heart`, `icon_star`, `icon_shop`, `icon_goals`, `icon_staff`, `icon_journal`, and `icon_settings`. All are 256×256 transparent PNGs with pastel circular backplates.

## Textures (PNG)

`warm_wood_planks.png`, `mint_cream_floor_tiles.png`, `soft_linen.png`, and `mint_wall_panels.png`. These are starter albedo textures; create Godot `StandardMaterial3D` resources from them and tune UV scale / roughness per surface.

## Coordinate / placement notes

- Models use a Y-up scene convention suitable for Godot / glTF.
- Most props have their origin close to the bottom center so they can be placed on the floor at Y=0.
- The washer, dryer, espresso machine, character placeholders, and storefront are oriented with their visible front toward local +Z. The sample camera views from +Z.
- Check each model in Godot after import; the generation environment did not include a Godot executable, so no editor-side import test is claimed.

## License

These included GLBs, icons and textures were procedurally generated for this Sampay & Kape starter pack. No third-party packs are bundled. You may use and modify them in this project.
