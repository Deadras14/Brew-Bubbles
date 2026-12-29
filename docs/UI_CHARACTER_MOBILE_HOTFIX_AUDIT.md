# Sampay & Kape — UI, Character & Mobile Control Hotfix Audit

- **Pre-Hotfix Backup:** `sampay_kape_pre_mobile_hotfix_backup.tar.gz` (`57 MB`)
- **Main Scene:** `res://scenes/main.tscn` (`scripts/main.gd`) — ONE continuous open-plan café + laundry room.
- **HUD:** `res://scenes/ui/ShopHUD.tscn` (`scripts/ui/shop_hud.gd`) — rounded cream/mint/teal mobile HUD with single 3D back-wall `SAMPAY & KAPE` sign, hidden QA drawer (`F9`), and compact `420×46 px` tutorial pill.
- **Characters:** All 10 cozy human-like chibi GLBs (`staff_barista.glb`, `staff_laundry.glb`, `staff_manager.glb`, `customer_mina.glb`–`customer_child.glb`) are active; zero blue/red robot mannequins are used in gameplay.
- **Player Movement:** Unified in `PlayerHelper` (`res://scripts/characters/player_helper.gd`) supporting analog camera-relative `ShopVirtualJoystick` movement, desktop `WASD`/Arrow keys, and tap-to-move without competing controllers.
- **Contextual Interaction:** `ContextualInteractButton` (`res://scripts/ui/contextual_interact_button.gd`) dynamically resolves the nearest station within `2.65 m` and active `OrderManager` step.
