extends Node

## Central Game State & Scene Router.
## Manages transitions between Main Menu, Garage, Track Selection, and Active Race.

const SCENE_MAIN_MENU := "res://scenes/ui/MainMenu.tscn"
const SCENE_GARAGE := "res://scenes/garage/Garage.tscn"
const SCENE_RACE := "res://scenes/race/RaceScene.tscn"

var current_mode: String = "CAREER" # CAREER, QUICK_RACE, TIME_TRIAL, PRACTICE
var selected_track_id: String = "corporate_office"
var selected_difficulty: String = "Normal"
var custom_lap_count: int = 0 # 0 = use track default (or 1 for quick milestone race)
var last_race_summary: Dictionary = {}


func _ready() -> void:
	_register_default_input_actions()


func start_race(mode: String, track_id: String, difficulty: String = "Normal", lap_override: int = 0) -> void:
	current_mode = mode
	selected_track_id = track_id
	selected_difficulty = difficulty
	custom_lap_count = lap_override
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_RACE)


func open_garage() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_GARAGE)


func open_main_menu() -> void:
	get_tree().paused = false
	AudioManager.stop_race_loops()
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)


func _register_default_input_actions() -> void:
	_ensure_key_action("accelerate", [KEY_W, KEY_UP])
	_ensure_key_action("brake", [KEY_S, KEY_DOWN])
	_ensure_key_action("steer_left", [KEY_A, KEY_LEFT])
	_ensure_key_action("steer_right", [KEY_D, KEY_RIGHT])
	_ensure_key_action("drift", [KEY_SPACE])
	_ensure_key_action("boost", [KEY_SHIFT, KEY_Z])
	_ensure_key_action("jump", [KEY_C, KEY_Q])
	_ensure_key_action("use_powerup", [KEY_E, KEY_F])
	_ensure_key_action("pause_game", [KEY_ESCAPE, KEY_P])


func _ensure_key_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		if not InputMap.action_has_event(action_name, ev):
			InputMap.action_add_event(action_name, ev)
