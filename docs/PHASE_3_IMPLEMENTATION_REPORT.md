# Sampay & Kape — Phase 3 Implementation Report

## 1. Core Movement & Navigation Systems
- **Player Helper (`scripts/characters/player_helper.gd`, `scenes/characters/PlayerHelper.tscn`):** `CharacterBody3D` + `NavigationAgent3D` tap-to-move controller supporting mouse and touch input, station arrival facing, mid-move retargeting without teleporting, unreachable-target rejection, and `Walk`/`Idle` animation sync.
- **Shop Navigation (`scripts/systems/shop_navigation.gd`):** Bakes a single connected `NavigationMesh` (`53` polygons) across the shared Café + Laundry floor and spawns matching `StaticBody3D` colliders for all 9 furniture obstacles and 4 outer walls.
- **Customer Visit State Machine & Manager (`scripts/characters/customer_actor.gd`, `scripts/systems/customer_visit_manager.gd`):**
  - Full visit flow: `ENTERING -> QUEUING -> ORDERING -> WALKING_TO_SEAT -> WAITING_SEATED -> GENTLE_REMINDER -> WALKING_TO_PICKUP -> LEAVING_HAPPILY / LEAVING_PATIENCE_EXPIRED`.
  - Exclusive 4-slot queue reservation with automatic queue advancement when a customer moves to seating or leaves.
  - Exclusive café seat reservation (`Sitting Idle` clip on café chairs, standing waiting fallback when chairs are full).
  - Deterministic QA seed option, bounded `max_active_customers`, app pause/resume timer suspension, and safe stuck-state cleanup.
- **Collapsible QA Debug Drawer (`scripts/ui/phase3_debug_panel.gd`):** Collapsed behind a compact `Phase 3 QA` button (Spawn 1, Spawn 3 Queue Test, Advance Waiting Visit, Test Patience Exit, Pause/Resume Spawning, Reset Queue, Demo Carry Prop, Teleport Helper to Start, Print Customer States, Clear Customers).
- **UI/World Input Separation (`scripts/main.gd`):** `_unhandled_input` ignores taps when paused or when any HUD modal is open (`ShopHUD.is_modal_open()`), and UI controls consume their own mouse/touch events.
