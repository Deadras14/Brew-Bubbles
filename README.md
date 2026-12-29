# Sampay & Kape — Godot 4.8 Starter Pack

An original cozy 3D laundry shop + coffee shop starter kit for Android and iOS.

## What this pack includes

- **21 original GLB models**: two-zone shop shell, storefront façade, blank shop sign, 3 washer / dryer variants, folding station, laundry basket, detergent bottle, drying rack, hanging laundry, espresso machine, café counter, takeaway cup, café table, café chair, service bell, potted plant, supply shelf, and two chibi character placeholders.
- **13 PNG UI icons** for washer, coffee, basket, hanger, towel, coin, heart, star, shop, goals, staff, journal, and settings.
- **4 PNG textures** for warm wood planks, mint / cream floor tiles, soft linen, and mint wall panels.
- **Godot preview project** with an angled interior view and a separate storefront preview.
- **Phase 0–11 AI build prompts**, master rules, and an asset manifest.

## Visual direction

The art uses a warm pastel palette, rounded toy-like forms, gentle lighting, and a friendly small-shop mood. It is an original Sampay & Kape design. The supplied screenshots are treated only as broad mood references; their exact branding, UI, characters, and artwork are not copied.

## Open in Godot

1. Extract the ZIP to a folder you can edit.
2. Install / open **Godot 4.8**.
3. In the Project Manager choose **Import** and select the extracted `project.godot` file.
4. Let Godot import the `.glb` and `.png` resources.
5. Open `scenes/main.tscn` and press **F6** to run the interior preview, or press **F5** to run the configured main scene.
6. To view the exterior, open `scenes/storefront_preview.tscn` and press **F6**.

The interior preview contains a simple OPEN SHOP / CLOSE SHOP visual toggle. It is not yet the full order-management game. Build the real gameplay by following the phase prompts in `docs/`.

## Important character note

`chibi_customer_placeholder.glb` and `chibi_barista_placeholder.glb` are **static, unrigged placeholder meshes**. They are included to establish scale and visual direction. They do not contain a skeleton, skin weights, or animation clips. Phase 3 instructs the AI to create / import a proper rigged cast or use a temporary, clearly labelled movement solution until that is ready.

## Asset use and license

All models, icons, and textures in this starter pack were procedurally created for Sampay & Kape in this task. No third-party model or texture packs are included. You may use and modify these included assets in your Sampay & Kape project. The included assets are not a claim that the entire finished game is complete or that a platform store will accept it.

## Included source

`build_assets.py` generates the starter GLB models, textures, and icons. Keep it with the project if you want to regenerate the visual pack. The generated files are already included under `assets/`.

## Current limitations

- This is a **starter asset pack and preview project**, not a fully playable finished game.
- No final rigged / animated character set, production soundtrack, finalized sound effects, complete particle system, full order systems, or complete mobile export builds are included yet.
- The Godot project could not be run in the Godot editor in the generation environment because the Godot executable was not available. Import and runtime verification must be done in Godot 4.8 on your computer.

## Build sequence

Paste `docs/MASTER_RULES.txt` into your AI chat first, then paste one `docs/PHASE_00...PHASE_11` prompt at a time. Attach the current project ZIP and fix all reported issues before moving on.


## Character / Gameplay / UI Repair Pass

A source-level repair pass was applied to the uploaded project. See:
- `docs/REPAIR_AUDIT.md`
- `docs/CHARACTER_FACE_REPAIR_REPORT.md`
- `docs/CHARACTER_ANIMATION_REPAIR_REPORT.md`
- `docs/UI_BUTTON_FUNCTIONALITY_MATRIX.md`
- `docs/GAMEPLAY_SERVICE_REPAIR_REPORT.md`
- `docs/REPAIR_TEST_REPORT.md`
- `docs/PHASE_COMPLETION_GATE.md`
- `docs/RUN_REPAIR_TESTS.md`

Important: Godot 4.8 runtime tests were not executed in the preparation
environment because no Godot executable was available. The phase gate
remains NOT PASSED until the focused and regression tests are run in
Godot 4.8 and visual/mobile QA is completed.
