# Phase 0 — Import and First Run Guide (Godot 4.8)

## 1. Open and Import the Project
1. Make sure the project folder is extracted to a normal writable folder (do not run from inside a `.zip` archive).
2. Launch **Godot 4.8** (`4.8.stable`).
3. In the Project Manager, click **Import**, select `project.godot` inside this folder, and click **Import & Edit**.
4. Wait for Godot to finish scanning and importing all 21 `.glb` models, 13 `.png` UI icons, and 4 `.png` textures under `res://assets/`.
5. Check the **Output** panel at the bottom of the editor and confirm there are no red parser errors or missing-resource warnings.

## 2. Run the Interior Preview (`scenes/main.tscn`)
- `project.godot` sets `res://scenes/main.tscn` as the main scene.
- Press **F5** (Run Project) from anywhere in the editor, **or** double-click `res://scenes/main.tscn` in the FileSystem dock and press **F6** (Run Current Scene).
- You should see the angled top-down interior with the **Café zone** on the left (counter, espresso machine, cup, bell, table, chairs) and the **Laundry zone** on the right (washers, coral dryer, folding station, basket, drying rack, wall shelf).
- Click **OPEN SHOP** to confirm it toggles the button text (`OPEN SHOP` / `CLOSE SHOP`) and updates the preview status label.

## 3. Run the Storefront Preview (`scenes/storefront_preview.tscn`)
1. In the FileSystem dock, double-click `res://scenes/storefront_preview.tscn`.
2. Press **F6** (Run Current Scene) to view the exterior shop façade and `SAMPAY & KAPE` sign.

## 4. Phase 0 Scope Reminder
- This scene is a **visual blockout preview only**. No customer AI, orders, economy, saving, staff, or weather systems are implemented yet.
- `chibi_barista_placeholder.glb` and `chibi_customer_placeholder.glb` are **static, unrigged placeholder meshes** (not animated).
- Keep `build_assets.py` in the project root if you need to adjust and regenerate starter GLB models later.

## 5. Common Fixes
- **Missing resource or blank mesh:** Right-click `res://assets/` in the FileSystem dock and choose **Reimport**, or close Godot, delete the `.godot/` cache folder, and reopen `project.godot`.
- **Window does not appear or looks off:** Confirm Godot version is **4.8** (`Help -> About Godot`) and that `project.godot` uses `gl_compatibility`.
