class_name DayController
extends Node

## Manages the in-game Day 1-5 clock (8:00 AM -> 6:00 PM), shop open/close lifecycle,
## pause/resume safety, and end-of-day results + save trigger.

signal day_started(day_number: int, day_config: Dictionary)
signal clock_updated(day_number: int, time_text: String, progress: float)
signal day_ended(summary: Dictionary)

@export var day_duration_override: float = 0.0 # Set > 0 in tests for fast day-end simulation.

var day_running: bool = false
var day_paused: bool = false
var elapsed_seconds: float = 0.0
var total_day_seconds: float = GameBalance.DEFAULT_DAY_DURATION_SECONDS
var current_day_config: Dictionary = {}

func _gs() -> Node:
	return get_node_or_null("/root/GameState")

func _sm() -> Node:
	return get_node_or_null("/root/SaveManager")

func prepare_day(day_number: int) -> Dictionary:
	current_day_config = GameBalance.get_day_config(day_number)
	total_day_seconds = day_duration_override if day_duration_override > 0.0 else float(current_day_config["duration"])
	elapsed_seconds = 0.0
	day_running = false
	day_paused = false
	# GameState owns day counters. A fresh game or start_next_day already
	# resets them; preparing the scene on boot must preserve loaded totals.
	clock_updated.emit(day_number, format_clock_time(0.0), 0.0)
	day_started.emit(day_number, current_day_config)
	return current_day_config

func start_day() -> void:
	day_running = true
	day_paused = false

func set_paused(paused: bool) -> void:
	day_paused = paused

func end_day_now() -> Dictionary:
	day_running = false
	var gs := _gs()
	var sm := _sm()
	var summary: Dictionary = gs.build_day_summary() if gs != null else {}
	if sm != null:
		sm.save_game()
	day_ended.emit(summary)
	return summary

func start_next_day() -> Dictionary:
	var gs := _gs()
	var sm := _sm()
	if gs != null:
		gs.advance_to_next_day()
	if sm != null:
		sm.save_game()
	var next_day: int = int(gs.current_day) if gs != null else 1
	return prepare_day(next_day)

func _process(delta: float) -> void:
	if not day_running or day_paused:
		return
	step_day(delta)

func step_day(delta: float) -> void:
	if not day_running or day_paused:
		return
	elapsed_seconds = minf(total_day_seconds, elapsed_seconds + delta)
	var progress := clampf(elapsed_seconds / maxf(1.0, total_day_seconds), 0.0, 1.0)
	var gs := _gs()
	var day_num: int = int(gs.current_day) if gs != null else 1
	clock_updated.emit(day_num, format_clock_time(progress), progress)
	if elapsed_seconds >= total_day_seconds:
		end_day_now()

func format_clock_time(progress: float) -> String:
	# 8:00 AM (480 min) to 6:00 PM (1080 min) = 600 in-game minutes.
	var total_minutes := 480 + int(progress * 600.0)
	total_minutes = int(floorf(float(total_minutes) / 15.0)) * 15 # Clean 15-minute increments.
	var hour_24 := int(floorf(float(total_minutes) / 60.0)) % 24
	var minute := total_minutes % 60
	var suffix := "AM" if hour_24 < 12 else "PM"
	var hour_12 := hour_24 % 12
	if hour_12 == 0:
		hour_12 = 12
	return "%d:%02d %s" % [hour_12, minute, suffix]
