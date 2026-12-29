extends Node

## Modular offline AudioManager (Autoload: AudioManager).
## Configures Master, Music, SFX, and UI buses safely, plays pooled SFX with anti-spam cooldown,
## and degrades gracefully if any audio asset is missing.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_PATH := "res://assets/audio/music/shop_daytime_loop.wav"
const SFX_POOL_SIZE: int = 8
const EVENT_COOLDOWN_SEC: float = 0.06

const EVENT_TO_FILE: Dictionary = {
    "ui_button_pressed": "ui_tap.wav",
    "ui_panel_toggle": "ui_panel.wav",
    "order_created": "order_new.wav",
    "laundry_basket_placed": "laundry_basket.wav",
    "washer_starts": "washer_start.wav",
    "wash_complete": "wash_complete.wav",
    "dryer_starts": "dryer_start.wav",
    "dry_complete": "dry_complete.wav",
    "folding_complete": "fold_complete.wav",
    "coffee_brew_starts": "coffee_brew.wav",
    "coffee_ready": "coffee_ready.wav",
    "service_served": "coin_reward.wav",
    "coins_earned": "coin_reward.wav",
    "combo_bonus": "combo_bonus.wav",
    "order_warning": "warning_soft.wav",
    "day_results": "day_results.wav",
}

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _stream_cache: Dictionary = {}
var _last_played_msec: Dictionary = {}
var _paused: bool = false
var _ui_enabled: bool = true

func _ready() -> void:
    _ensure_audio_buses()
    _build_players()
    var sm := get_node_or_null("/root/SettingsManager")
    if sm != null:
        apply_settings(sm)

func apply_settings(settings: Node) -> void:
    if settings == null:
        return
    _set_bus_linear("Master", float(settings.master_volume))
    _set_bus_linear("Music", float(settings.music_volume))
    _set_bus_linear("SFX", float(settings.sfx_volume))
    _ui_enabled = bool(settings.ui_sounds_enabled)
    _set_bus_linear("UI", float(settings.sfx_volume) if _ui_enabled else 0.0)

func start_shop_music() -> void:
    if _music_player == null or _music_player.playing:
        return
    if not ResourceLoader.exists(MUSIC_PATH):
        return
    var stream := load(MUSIC_PATH) as AudioStream
    if stream == null:
        return
    if stream is AudioStreamWAV:
        (stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
    _music_player.stream = stream
    _music_player.play()

func stop_shop_music() -> void:
    if _music_player != null:
        _music_player.stop()

func set_paused(paused: bool) -> void:
    _paused = paused
    if _music_player != null:
        _music_player.stream_paused = paused
    for p in _sfx_pool:
        p.stream_paused = paused

func play_event(event_name: String) -> bool:
    if _paused or not EVENT_TO_FILE.has(event_name):
        return false
    var is_ui := event_name.begins_with("ui_")
    if is_ui and not _ui_enabled:
        return false

    var now_msec := Time.get_ticks_msec()
    var prev_msec := int(_last_played_msec.get(event_name, -1000))
    if (now_msec - prev_msec) < int(EVENT_COOLDOWN_SEC * 1000.0):
        return false # Anti-spam cooldown.
    _last_played_msec[event_name] = now_msec

    var path := SFX_DIR + str(EVENT_TO_FILE[event_name])
    var stream := _get_stream(path)
    if stream == null:
        return false # Missing audio never breaks gameplay.

    var player := _sfx_pool[_pool_cursor % _sfx_pool.size()]
    _pool_cursor += 1
    player.bus = "UI" if is_ui else "SFX"
    player.stream = stream
    player.play()
    return true

func _get_stream(path: String) -> AudioStream:
    if _stream_cache.has(path):
        return _stream_cache[path] as AudioStream
    if not ResourceLoader.exists(path):
        return null
    var loaded := load(path) as AudioStream
    _stream_cache[path] = loaded
    return loaded

func _ensure_audio_buses() -> void:
    for bus_name in ["Music", "SFX", "UI"]:
        if AudioServer.get_bus_index(bus_name) == -1:
            var idx := AudioServer.bus_count
            AudioServer.add_bus(idx)
            AudioServer.set_bus_name(idx, bus_name)
            AudioServer.set_bus_send(idx, "Master")

func _set_bus_linear(bus_name: String, linear_vol: float) -> void:
    var idx := AudioServer.get_bus_index(bus_name)
    if idx == -1:
        return
    if linear_vol <= 0.001:
        AudioServer.set_bus_mute(idx, true)
    else:
        AudioServer.set_bus_mute(idx, false)
        AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear_vol, 0.001, 1.0)))

func _build_players() -> void:
    _music_player = AudioStreamPlayer.new()
    _music_player.name = "MusicPlayer"
    _music_player.bus = "Music"
    add_child(_music_player)

    for i in range(SFX_POOL_SIZE):
        var p := AudioStreamPlayer.new()
        p.name = "SfxPlayer_%d" % i
        p.bus = "SFX"
        add_child(p)
        _sfx_pool.append(p)
