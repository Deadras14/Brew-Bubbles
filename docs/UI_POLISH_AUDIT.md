# Sampay & Kape — Complete UI Polish Audit

- **Pre-Polish Backup:** `sampay_kape_pre_ui_polish_backup.tar.gz` (`57 MB`).
- **Shared Cozy Theme Created:** `res://assets/ui/cozy_shop_theme.tres` (`#FFF8E8` cream panels, `#C8AD83` tan outlines, `#4C9B72` / `#2E7772` rounded buttons with hover/pressed/disabled states, `#4C463D` warm ink). Applied to `ShopHUD/SafeAreaMargin` so every modal inherits consistent styling with zero generic gray Godot buttons.
- **Top-Right Coins Capsule Cleaned:** Removed the fake star/dash placeholder; displays real `GameState.coins` with crisp spacing.
- **Unobscured 3D Shop Sign & Auto-Dismissing Toast:** Enlarged 3D back-wall `SAMPAY & KAPE` sign (`font_size = 56`, `y = 2.02`), kept HUD plaque hidden (no doubled title), and moved `status_banner` into a compact auto-dismissing toast (`3.5 s` when open) tucked under Top-Left with `MOUSE_FILTER_IGNORE`.
- **Zero Input-Blocking Overlays:** `Phase3DebugPanel` (`layer = 20`) and all layout containers use `MOUSE_FILTER_IGNORE`; all modals use `MOUSE_FILTER_STOP`.
