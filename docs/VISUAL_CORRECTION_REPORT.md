# Sampay & Kape — Visual Correction Report (Image 2 -> Image 1)

1. **Replaced Robot Mannequins with Cozy Human-Like Chibis:** Removed blue/red mannequins (`mannequin-man.glb`, `mannequin-woman.glb`) from `main.gd`, `customer_profile.gd`, and all reusable customer/staff scenes; restored all 10 human-like chibi models with untouched natural skin, hair, and outfit materials.
2. **Softened Floor Palette (Less Orange, Warmer Honey-Oak):** Updated `assets/materials/M_Wood_Honey.tres` to calm honey-oak `#D9BF9A` with subtle plank lines, mint wainscoting (`#A8D0BE`), cream upper walls (`#F3EDE0`), timber trim, back-wall daylight windows, entrance welcome mat, and café accent rug.
3. **Removed Doubled Shop Name Sign:** Hid the overlapping HUD top-center `ShopNamePlaque` so the 3D back-wall **SAMPAY & KAPE** sign and garlands read cleanly without doubling.
4. **Removed Debug Clutter from Normal Gameplay:** Hid `Phase 3 QA` button by default (`F9` toggles it for QA) and disabled floating 3D debug/name labels above normal gameplay characters.
5. **Compacted Tutorial Overlay:** Reduced `TutorialOverlay` to a sleek `420×46 px` pill (`12 px` font, compact `Next`/`Skip` buttons) that never covers the shop or characters.
