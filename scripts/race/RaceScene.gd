class_name RaceScene
extends Node3D

## Root Race Scene orchestrating the selected Track environment, RacingCamera, RaceManager, and RaceHUD.

var track: TrackCourse
var camera: RacingCamera
var race_manager: RaceManager
var hud: RaceHUD


func _ready() -> void:
	var track_id := GameManager.selected_track_id
	var track_info := TrackCatalog.get_track(track_id)
	var scene_path := str(track_info.get("scene_path", "res://scenes/environments/CorporateOffice.tscn"))

	if ResourceLoader.exists(scene_path):
		var packed := load(scene_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			if inst is TrackCourse:
				track = inst
				add_child(track)

	if track == null:
		track = CorporateOfficeMap.new()
		track.name = "CorporateOffice"
		add_child(track)

	camera = RacingCamera.new()
	camera.name = "RacingCamera"
	add_child(camera)
	camera.make_current()

	race_manager = RaceManager.new()
	race_manager.name = "RaceManager"
	add_child(race_manager)

	var lap_override := GameManager.custom_lap_count
	race_manager.initialize_race(
		track,
		camera,
		GameManager.current_mode,
		track_id,
		GameManager.selected_difficulty,
		lap_override
	)

	hud = RaceHUD.new()
	hud.name = "RaceHUD"
	add_child(hud)
	hud.setup(race_manager, track)
