# Phase 1 — Backup, Restore & Mobile Export Preparation (`Sampay & Kape`)

## 1. Backing Up Your Godot Project
1. Close Godot 4.8 so no cache files are locked.
2. Copy or zip `/Users/emerson/Sampay_Kape` as `Sampay_Kape_Phase1_Verified.zip` (you can exclude `.godot/` to keep the ZIP small).

## 2. Finding Your Local `user://` Save Folder
- In Godot 4.8: **Project → Open User Data Folder**.
- On macOS: `~/Library/Application Support/Godot/app_userdata/Sampay & Kape - Cozy Shop/`.
- You will see `sampay_kape_save.json`, `sampay_kape_save.backup.json`, and `sampay_kape_settings.json`.

## 3. Restoring a Backup Safely
- If `sampay_kape_save.json` is ever damaged, `SaveManager.load_game()` automatically loads `sampay_kape_save.backup.json` on next launch.
- To restore manually: close the game, copy `sampay_kape_save.backup.json` over `sampay_kape_save.json`, and relaunch.

## 4. Resetting Progress Safely
- `SaveManager.reset_progress(true)` requires explicit confirmation (`confirmed == true`), resets only `GameState` progression, and preserves `SettingsManager` preferences.

## 5. Android & iOS Export Preparation (Not Yet Built/Signed)
- **Android:** Install Godot 4.8 Export Templates (**Editor → Manage Export Templates**), install Android SDK + OpenJDK 17, configure an Android export preset in **Project → Export** with Landscape orientation, `gl_compatibility`, and no Internet permission required.
- **iOS:** Requires macOS + Xcode + Apple Developer signing team configured in Xcode after exporting the `.xcodeproj` from Godot 4.8.
- *No signing keys, certificates, or store-ready binaries are created in Phase 1.*
