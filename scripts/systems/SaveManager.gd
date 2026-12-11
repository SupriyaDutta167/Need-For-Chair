extends Node

## Local persistence manager with a modular provider boundary.
## Phase 1 uses local JSON storage at user://save_data.json.
## Phase 2 can attach a CloudPersistenceAdapter implementing load_profile / save_profile
## with conflict resolution against local timestamps.

const SAVE_PATH := "user://need_for_chairs_save.json"
const SAVE_VERSION := 1

var _cached_data: Dictionary = {}


func _ready() -> void:
	load_data()


func get_default_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"player_name": "Alex Mercer (Intern)",
		"credits": 500,
		"career_stage": 0,
		"career_completed": false,
		"selected_chair": "intern_chair",
		"unlocked_chairs": ["intern_chair"],
		"chair_configs": {
			"intern_chair": {
				"paint": "slate",
				"wheel": "standard_nylon",
				"upgrades": {"engine": 0, "handling": 0, "boost": 0},
			},
			"developer_chair": {
				"paint": "cobalt",
				"wheel": "standard_nylon",
				"upgrades": {"engine": 0, "handling": 0, "boost": 0},
			},
			"manager_chair": {
				"paint": "crimson",
				"wheel": "standard_nylon",
				"upgrades": {"engine": 0, "handling": 0, "boost": 0},
			},
			"ceo_throne": {
				"paint": "obsidian",
				"wheel": "standard_nylon",
				"upgrades": {"engine": 0, "handling": 0, "boost": 0},
			},
		},
		"unlocked_wheels": ["standard_nylon"],
		"best_times": {},
		"settings": {
			"graphics_preset": "High",
			"gyro_steering": false,
			"gyro_sensitivity": 1.4,
			"master_volume": 0.85,
			"music_volume": 0.65,
			"sfx_volume": 0.9,
			"show_fps": true,
		},
		"updated_unix": 0,
	}


func load_data() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		_cached_data = get_default_save_data()
		save_data()
		return _cached_data

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		_cached_data = get_default_save_data()
		return _cached_data

	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_cached_data = get_default_save_data()
		save_data()
		return _cached_data

	_cached_data = _merge_defaults(get_default_save_data(), parsed)
	return _cached_data


func save_data() -> void:
	_cached_data["updated_unix"] = int(Time.get_unix_time_from_system())
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: Could not open save file for writing.")
		return
	file.store_string(JSON.stringify(_cached_data, "\t"))
	file.close()


func get_data() -> Dictionary:
	if _cached_data.is_empty():
		load_data()
	return _cached_data


func reset_save() -> void:
	_cached_data = get_default_save_data()
	save_data()


func _merge_defaults(defaults: Dictionary, loaded: Dictionary) -> Dictionary:
	var merged := defaults.duplicate(true)
	for key in loaded.keys():
		if merged.has(key) and typeof(merged[key]) == TYPE_DICTIONARY and typeof(loaded[key]) == TYPE_DICTIONARY:
			merged[key] = _merge_defaults(merged[key], loaded[key])
		else:
			merged[key] = loaded[key]
	return merged
