# Sampay & Kape — Phase 2 Mobile Optimization Report

## 1. Renderer & Project Target
- **Renderer:** `gl_compatibility` (mobile-friendly OpenGL ES 3 / WebGL2 compatible path).
- **Orientation:** Landscape (`1280×720` reference viewport, `canvas_items` stretch with `expand` aspect).
- **Offline:** 100% offline; zero network calls, zero third-party SDKs.

## 2. Scene Optimization Measures Implemented
1. **Deduplication & Instancing:**
   - Removed 7 byte-identical duplicate character GLBs from `Archive(3)`.
   - Repeated stations (`coin-washer-row.glb` ×2, `washer-dryer-stack.glb` ×2, `interior_floor_panel.glb` ×12, `mint_wall_panel.glb` ×10, `potted_plant.glb` ×4) reuse single imported resources and shared `scenes/props/*.tscn` scenes.
2. **Shared Material Library:**
   - Replaced per-call runtime `StandardMaterial3D.new()` allocations for wall bands and floors with 8 preloaded `.tres` resources under `res://assets/materials/`.
3. **Selective Shadow Casting:**
   - Only 1 real-time shadow-casting light (`KeyLight: DirectionalLight3D`, `shadow_opacity = 0.28`, `shadow_blur = 2.2`). `FillLight` has shadows disabled.
   - `SHADOW_CASTING_SETTING_OFF` applied to floors, walls, window frames, trim, rugs, welcome mat, garlands, plants, menu board, wall drying rack, baskets, and small café tabletop props (`espresso-machine`, `coffee-grinder`, `coffee-cups`, `barista-tools`, `pour-over-set`, `pastries`, `soap-vending-box`).
4. **High-Poly Exclusion:**
   - `village-bakery.glb` (293,201 verts) and `rhuf7ozl.glb` (319,345 verts) are excluded from the live interior and storefront scenes.
5. **Graphics Quality Presets (`SettingsManager.graphics_quality`):**
   - `Low`: Disables directional shadows and hides optional garlands/front plants while keeping all playable stations and characters visible.
   - `Balanced` (default): Soft shadows + full cozy decor.
   - `High`: Higher shadow blur (`2.6`) + full decor.

## 3. Honest Performance Testing Status
- **Desktop macOS (Godot 4.8):** Verified scene loading, instancing, navigation baking, and rendering with zero parser/import errors.
- **Physical Android / iOS devices:** **NOT TESTED** — real-device frame rate (FPS), GPU draw-call profiling, memory footprint, and thermal behavior have **not** been measured on physical phones/tablets yet.
