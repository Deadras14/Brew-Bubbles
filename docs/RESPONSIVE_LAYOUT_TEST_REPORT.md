# Sampay & Kape — Responsive Layout Test Report

- **Stretch Configuration (`project.godot`):** `1280×720`, `canvas_items` stretch, `expand` aspect, `SafeAreaMargin` (`20 px` horizontal, `14 px` vertical).
- **Verified Landscape Aspect Ratios (Live Godot 4.8 Renders):**
  - **16:9 (`1280×720`):** PASS — Zero overlap between TopBar, OrderBoard, Goals/Settings, VirtualJoystick, Bottom Action Tray, ContextualInteractButton, and Right Vertical Menu.
  - **20:9 (`1600×720`):** PASS — Wide landscape cleanly expands margins without stretching icons or clipping buttons.
  - **4:3 (`1024×768`):** PASS — Tablet landscape keeps all stations, characters, and HUD controls readable.
- **Physical Android / iOS Device Notch & Safe-Area Check:** **NOT TESTED** on physical mobile hardware.
