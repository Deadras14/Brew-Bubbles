# Phase 2.5 — Implementation Report (`Sampay & Kape`)

## Summary of Changes

1. **Reusable Character System (`Customer.tscn` & `Staff.tscn`):**
   - Created `res://scripts/characters/character_actor.gd` (`CharacterActor`), `res://scripts/characters/customer_actor.gd` (`CustomerActor`), and `res://scripts/characters/staff_actor.gd` (`StaffActor`).
   - Created `res://scenes/characters/Customer.tscn` and `res://scenes/characters/Staff.tscn` with `ModelPivot`, `GroundCheck`, `InteractionPoint`, `NameLabelAnchor`, `CollisionShape3D` (capsule), `NavigationAgent3D`, and `NameLabel`.
   - Automatic height normalization places adult characters at `1.66–1.74 m` and child (`customer_child.glb`) at `1.38 m` with feet aligned to `Y = 0.0`.
   - All 12 character GLBs remain documented as **static, unrigged** placeholders; subtle root-level idle bob (`enable_idle_bob`) is optional and easily disabled.

2. **Mobile-First Reusable HUD (`ShopHUD.tscn`):**
   - Created `res://scenes/ui/ShopHUD.tscn` and `res://scripts/ui/shop_hud.gd` (`ShopHUD`).
   - Built with responsive anchors, `MarginContainer` safe-area padding, `HBoxContainer`/`VBoxContainer`, `TextureRect` pill panels, and `TextureButton` controls (`>= 56 dp` touch targets) using the supplied PNG textures.
   - Includes Top-Left (`DAY 1`, `8:00 AM`, `OPEN SHOP` / `CLOSE SHOP`), Top-Center (`SAMPAY & KAPE` plaque), Top-Right (`Lv 1`, `250` S-Coins preview), Left (`Goals 0/3`), Right (`Supplies`, `Staff`, `Journal`, `Boost`, `Equip`), Bottom (`Basket`, `Washer`, `Iron`, `Towels`, `Parcel`), a hidden `ReservedOrderArea` for Phase 4, and a dismissible **"Coming in a Later Phase"** modal for unimplemented controls.
   - All buttons emit named signals (`open_shop_toggled`, `goals_pressed`, `side_menu_pressed`, `action_shortcut_pressed`) with hover, focus, pressed, and disabled visual feedback.

3. **Interior & Storefront Visual Composition, Camera, and Lighting:**
   - Updated `res://scenes/main.tscn` and `res://scripts/main.gd` to arrange washers/dryers along the back wall, detergent shelf & clothes rack on the back corners, central folding table in the middle, coffee counter + seating on the front-left, ironing/folding zone on the right, and 3 staff + 7 varied customers in open walkways.
   - Fixed the overexposure seen in the initial screenshot by enabling `TONE_MAPPER_FILMIC` (`tonemap_exposure = 0.80`), reducing `KeyLight` (`0.68`) + `FillLight` (`0.16`) + `ambient_light_energy` (`0.30`), and softening shadows (`shadow_opacity = 0.28`).
   - Tightened camera framing (`camera.size = 10.6`) so the room fills the landscape viewport cleanly.
   - Updated `res://scripts/storefront_preview.gd` and `res://scenes/storefront_preview.tscn` to use the modular `shop/` and `props/` GLBs with balanced lighting.

4. **Autoload / GameState Status:**
   - Verified `project.godot` currently has no Phase 1 `GameState` or `SaveManager` autoloads yet; no duplicate autoloads were created. Day, time, level, and coins are clearly marked as preview values and wired cleanly via setter methods on `ShopHUD`.

5. **Work Intentionally Deferred to Later Phases:**
   - Customer AI, pathfinding, queues, laundry/coffee order gameplay, economy balancing, staff hiring/AI, friendship progression, weather gameplay, skeletal character rigging/AnimationTree, and mobile device profiling.
