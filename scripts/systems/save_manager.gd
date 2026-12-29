extends Node

## Safe offline JSON SaveManager (Autoload: SaveManager).
## Implements staged temporary writes, automatic last-known-good .backup.json preservation,
## strict schema validation, legacy v0 migration, and backup recovery on primary corruption.

signal save_completed(success: bool, message: String)
signal load_completed(success: bool, recovered_from_backup: bool, message: String)

const SAVE_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://sampay_kape_save.json"

var save_path: String = DEFAULT_SAVE_PATH
var last_error: String = ""
var last_load_recovered_from_backup: bool = false

func _gs() -> Node:
    return get_node_or_null("/root/GameState")

func get_backup_path(primary_path: String = "") -> String:
    var p := primary_path if not primary_path.is_empty() else save_path
    if p.ends_with(".json"):
        return p.substr(0, p.length() - 5) + ".backup.json"
    return p + ".backup"

func save_game(custom_path: String = "") -> bool:
    var target_path := custom_path if not custom_path.is_empty() else save_path
    var tmp_path := target_path + ".tmp"
    var backup_path := get_backup_path(target_path)
    var gs := _gs()
    var payload := {
        "schema_version": SAVE_VERSION,
        "save_version": SAVE_VERSION,
        "timestamp_unix": int(Time.get_unix_time_from_system()),
        "state": gs.to_save_dict() if gs != null else {},
    }
    var json_text := JSON.stringify(payload, "\t")

    # 1. Staged write to temporary file.
    var tmp_file := FileAccess.open(tmp_path, FileAccess.WRITE)
    if tmp_file == null:
        last_error = "Could not open temporary save file: " + tmp_path
        push_warning("SaveManager: " + last_error)
        save_completed.emit(false, last_error)
        return false
    tmp_file.store_string(json_text)
    tmp_file.close()

    # 2. Verify temporary file parses & validates cleanly.
    var verify_parsed := _read_and_validate_file(tmp_path)
    if verify_parsed.is_empty():
        last_error = "Staged save failed validation."
        save_completed.emit(false, last_error)
        return false

    # 3. Preserve previous valid primary save as backup (never overwrite valid backup with corrupt primary).
    if FileAccess.file_exists(target_path) and not _read_and_validate_file(target_path).is_empty():
        var prev_text := FileAccess.get_file_as_string(target_path)
        var bak := FileAccess.open(backup_path, FileAccess.WRITE)
        if bak != null:
            bak.store_string(prev_text)
            bak.close()

    # 4. Write validated payload to primary save & remove temp file.
    var out_file := FileAccess.open(target_path, FileAccess.WRITE)
    if out_file == null:
        last_error = "Could not open primary save file for writing: " + target_path
        push_warning("SaveManager: " + last_error)
        save_completed.emit(false, last_error)
        return false
    out_file.store_string(json_text)
    out_file.close()
    DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

    # 5. Final read-back validation before reporting success.
    if _read_and_validate_file(target_path).is_empty():
        last_error = "Primary save failed post-write validation."
        save_completed.emit(false, last_error)
        return false

    last_error = ""
    save_completed.emit(true, "Saved cleanly.")
    return true

func load_game(custom_path: String = "") -> bool:
    var target_path := custom_path if not custom_path.is_empty() else save_path
    var backup_path := get_backup_path(target_path)
    last_load_recovered_from_backup = false

    if not FileAccess.file_exists(target_path) and not FileAccess.file_exists(backup_path):
        last_error = "No existing save file; using defaults."
        load_completed.emit(false, false, last_error)
        return false

    # Try primary save first.
    if FileAccess.file_exists(target_path):
        var primary_state := _read_and_validate_file(target_path)
        if not primary_state.is_empty():
            _apply_state(primary_state)
            last_error = ""
            load_completed.emit(true, false, "Loaded primary save.")
            return true
        push_warning("SaveManager: Primary save is corrupted or invalid; attempting backup recovery.")

    # Attempt backup recovery without destroying the corrupt primary file.
    if FileAccess.file_exists(backup_path):
        var backup_state := _read_and_validate_file(backup_path)
        if not backup_state.is_empty():
            _apply_state(backup_state)
            last_load_recovered_from_backup = true
            last_error = "Recovered from backup save."
            load_completed.emit(true, true, last_error)
            return true

    # Both primary and backup unavailable/corrupt -> keep safe defaults without deleting corrupt files.
    last_error = "Corrupted save file detected; keeping safe defaults."
    push_warning("SaveManager: " + last_error)
    var gs := _gs()
    if gs != null:
        gs.reset_to_defaults()
    load_completed.emit(false, false, last_error)
    return false

func reset_progress(confirmed: bool, custom_path: String = "") -> bool:
    if not confirmed:
        last_error = "Reset requires explicit confirmation."
        return false
    var target_path := custom_path if not custom_path.is_empty() else save_path
    var gs := _gs()
    if gs != null:
        gs.reset_to_defaults()
    return save_game(target_path)

func _apply_state(state_dict: Dictionary) -> void:
    var gs := _gs()
    if gs != null:
        gs.from_save_dict(state_dict)

func _read_and_validate_file(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var raw_text := FileAccess.get_file_as_string(path)
    var parsed: Variant = JSON.parse_string(raw_text)
    if parsed == null or not (parsed is Dictionary):
        return {}

    var migrated := _migrate_payload(parsed as Dictionary)
    var state_var: Variant = migrated.get("state", null)
    if not (state_var is Dictionary):
        return {}
    var st := state_var as Dictionary

    # Validate critical numeric types & ranges.
    var day_var: Variant = st.get("current_day", 1)
    var coins_var: Variant = st.get("coins", GameBalance.STARTING_COINS)
    if not (day_var is int or day_var is float):
        return {}
    if not (coins_var is int or coins_var is float):
        return {}
    if int(day_var) < 1 or int(coins_var) < 0:
        return {}
    return st

func _migrate_payload(raw: Dictionary) -> Dictionary:
    var version := int(raw.get("schema_version", raw.get("save_version", 0)))
    if version >= SAVE_VERSION and raw.has("state"):
        return raw

    # Migrate legacy v0 flat saves (e.g., {"day": 4, "coins": 510, "shop_name": "..."}).
    var state_out := {
        "current_day": raw.get("current_day", raw.get("day", 1)),
        "coins": raw.get("coins", GameBalance.STARTING_COINS),
        "shop_name": raw.get("shop_name", GameBalance.DEFAULT_SHOP_NAME),
        "unlocked_features": raw.get("unlocked_features", ["laundry_basic"]),
        "tutorials_completed": raw.get("tutorials_completed", {}),
        "completed_days_history": raw.get("completed_days_history", []),
    }
    return {
        "schema_version": SAVE_VERSION,
        "save_version": SAVE_VERSION,
        "state": state_out,
    }
