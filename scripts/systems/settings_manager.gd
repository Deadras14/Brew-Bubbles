extends Node

## User accessibility, audio, and comfort preferences (Autoload: SettingsManager).
## Persists cleanly to user://sampay_kape_settings.json and notifies listeners immediately.

signal settings_changed()

const DEFAULT_SETTINGS_PATH := "user://sampay_kape_settings.json"
const VALID_QUALITY_PRESETS: Array[String] = ["Low", "Balanced", "High"]

var settings_path: String = DEFAULT_SETTINGS_PATH
var master_volume: float = 0.85
var music_volume: float = 0.55
var sfx_volume: float = 0.85
var ui_sounds_enabled: bool = true
var vibration_enabled: bool = true
var reduced_motion: bool = false
var reduced_particles: bool = false
var ui_scale: float = 1.0
var graphics_quality: String = "Balanced"
var joystick_sensitivity: float = 1.0
var left_handed_controls: bool = false
var tutorials_disabled: bool = false

func _ready() -> void:
    load_settings()

func apply_and_save() -> void:
    _sync_audio_buses()
    save_settings()
    settings_changed.emit()

func save_settings(custom_path: String = "") -> bool:
    var target := custom_path if not custom_path.is_empty() else settings_path
    var data := {
        "master_volume": master_volume,
        "music_volume": music_volume,
        "sfx_volume": sfx_volume,
        "ui_sounds_enabled": ui_sounds_enabled,
        "vibration_enabled": vibration_enabled,
        "reduced_motion": reduced_motion,
        "reduced_particles": reduced_particles,
        "ui_scale": clampf(ui_scale, 0.85, 1.25),
        "graphics_quality": graphics_quality if VALID_QUALITY_PRESETS.has(graphics_quality) else "Balanced",
        "joystick_sensitivity": clampf(joystick_sensitivity, 0.5, 1.5),
        "left_handed_controls": left_handed_controls,
        "tutorials_disabled": tutorials_disabled,
    }
    var file := FileAccess.open(target, FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(JSON.stringify(data, "\t"))
    file.close()
    return true

func load_settings(custom_path: String = "") -> bool:
    var target := custom_path if not custom_path.is_empty() else settings_path
    if not FileAccess.file_exists(target):
        _sync_audio_buses()
        return false
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(target))
    if not (parsed is Dictionary):
        _sync_audio_buses()
        return false
    var d := parsed as Dictionary
    master_volume = clampf(float(d.get("master_volume", 0.85)), 0.0, 1.0)
    music_volume = clampf(float(d.get("music_volume", 0.55)), 0.0, 1.0)
    sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
    ui_sounds_enabled = bool(d.get("ui_sounds_enabled", true))
    vibration_enabled = bool(d.get("vibration_enabled", true))
    reduced_motion = bool(d.get("reduced_motion", false))
    reduced_particles = bool(d.get("reduced_particles", false))
    ui_scale = clampf(float(d.get("ui_scale", 1.0)), 0.85, 1.25)
    var q := str(d.get("graphics_quality", "Balanced"))
    graphics_quality = q if VALID_QUALITY_PRESETS.has(q) else "Balanced"
    joystick_sensitivity = clampf(float(d.get("joystick_sensitivity", 1.0)), 0.5, 1.5)
    left_handed_controls = bool(d.get("left_handed_controls", false))
    tutorials_disabled = bool(d.get("tutorials_disabled", false))
    _sync_audio_buses()
    settings_changed.emit()
    return true

func _sync_audio_buses() -> void:
    var am := get_node_or_null("/root/AudioManager")
    if am != null and am.has_method("apply_settings"):
        am.apply_settings(self)
