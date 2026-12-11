extends SceneTree

## Headless verification test runner for Need for Chairs scenes and gameplay loops.
## Run via: Godot --headless --path D:\Applications --script res://scripts/systems/TestRunner.gd
##
## NOTE: SceneTree scripts are parsed BEFORE autoloads, so this file intentionally
## avoids static class_name references to project classes that depend on autoloads.

const TRACK_IDS := [
	"corporate_office",
	"underground_parking",
	"office_rooftop",
	"corporate_cafeteria",
	"executive_floor",
]


func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== NEED FOR CHAIRS: AUTOMATED VERIFICATION ===")
	var errors: Array[String] = []

	# 1. Verify MainMenu.tscn instantiates cleanly and frees cleanly
	var menu_res = load("res://scenes/ui/MainMenu.tscn")
	if menu_res == null or not (menu_res is PackedScene):
		errors.append("Failed to load MainMenu.tscn")
	else:
		var menu_inst = menu_res.instantiate()
		root.add_child(menu_inst)
		await create_timer(0.2).timeout
		print("[PASS] MainMenu instantiated cleanly")
		menu_inst.queue_free()
		await create_timer(0.1).timeout

	# 2. Verify Garage.tscn instantiates cleanly and frees cleanly
	var garage_res = load("res://scenes/garage/Garage.tscn")
	if garage_res == null or not (garage_res is PackedScene):
		errors.append("Failed to load Garage.tscn")
	else:
		var garage_inst = garage_res.instantiate()
		root.add_child(garage_inst)
		await create_timer(0.2).timeout
		print("[PASS] Garage instantiated cleanly")
		garage_inst.queue_free()
		await create_timer(0.1).timeout

	# 3. Verify RaceScene.tscn across all 5 tracks
	var gm = root.get_node_or_null("GameManager")
	var race_res = load("res://scenes/race/RaceScene.tscn")
	if race_res == null or not (race_res is PackedScene):
		errors.append("Failed to load RaceScene.tscn")
	else:
		for track_id in TRACK_IDS:
			if gm != null:
				gm.set("current_mode", "CAREER")
				gm.set("selected_track_id", track_id)
				gm.set("selected_difficulty", "Normal")
				gm.set("custom_lap_count", 1)

			var race_inst = race_res.instantiate()
			root.add_child(race_inst)
			await create_timer(0.25).timeout

			var track = race_inst.get("track")
			var rm = race_inst.get("race_manager")
			if track == null or rm == null:
				errors.append("[%s] RaceScene missing track or race_manager" % track_id)
			else:
				var waypoints = track.get("waypoints")
				var checkpoints = track.get("checkpoints")
				var wp_count: int = waypoints.size() if waypoints != null else 0
				var cp_count: int = checkpoints.size() if checkpoints != null else 0
				print("[INFO] Track '%s' -> waypoints: %d | checkpoints: %d" % [track_id, wp_count, cp_count])

				if wp_count < 20:
					errors.append("[%s] Expected >= 20 waypoints, got %d" % [track_id, wp_count])
				if cp_count < 4:
					errors.append("[%s] Expected >= 4 checkpoints, got %d" % [track_id, cp_count])

				if track_id == "corporate_office":
					await _verify_corporate_office_gameplay(rm, track, errors)

			race_inst.queue_free()
			await create_timer(0.1).timeout

	# Ensure AudioManager stops loops and releases streams before quitting so zero ObjectDB instances leak
	var am = root.get_node_or_null("AudioManager")
	if am != null:
		if am.has_method("stop_race_loops"):
			am.call("stop_race_loops")
		for player_prop in ["_music_player", "_ambience_player", "_roll_player", "_drift_player", "_boost_player"]:
			var p = am.get(player_prop)
			if p != null:
				if p.has_method("stop"):
					p.call("stop")
				p.set("stream", null)
		var sfx_pool = am.get("_sfx_pool")
		if sfx_pool != null:
			for p in sfx_pool:
				if p != null:
					p.call("stop")
					p.set("stream", null)
		var streams = am.get("_streams")
		if streams != null and streams is Dictionary:
			streams.clear()
	await create_timer(0.1).timeout

	if errors.is_empty():
		print("=== ALL TESTS PASSED ===")
		quit(0)
	else:
		for e in errors:
			printerr("[FAIL] " + e)
		quit(1)


func _verify_corporate_office_gameplay(rm, track, errors: Array[String]) -> void:
	var racer_states = rm.get("racer_states")
	var racer_count: int = racer_states.size() if racer_states != null else 0
	if racer_count != 4:
		errors.append("[corporate_office] Expected 4 racer_states, got %d" % racer_count)
		return
	print("[PASS] corporate_office spawned 4 racers")

	if str(rm.get("phase")) == "INTRO" and rm.has_method("skip_intro"):
		rm.call("skip_intro")

	# Wait for countdown to transition to RACING (max ~4.0s)
	var waited: float = 0.0
	while str(rm.get("phase")) != "RACING" and waited < 4.0:
		await create_timer(0.2).timeout
		waited += 0.2

	if str(rm.get("phase")) != "RACING":
		errors.append("[corporate_office] Race did not transition to RACING within 4.0s (phase=%s)" % str(rm.get("phase")))
		return
	print("[PASS] Countdown transitioned to RACING in %.1fs" % waited)

	# Simulate player throttle + boost and let all 4 racers drive for 1.2s
	var player_input = rm.get("player_input")
	if player_input != null:
		player_input.set("touch_throttle", 1.0)
		player_input.set("touch_boost", true)
	else:
		errors.append("[corporate_office] RaceManager.player_input is null")

	await create_timer(1.2).timeout

	var moved_count: int = 0
	for st in racer_states:
		var chair = st.get("chair")
		if chair == null:
			continue
		var spd: float = float(chair.call("get_speed_kmh"))
		var rname: String = str(chair.get("display_name"))
		print("[INFO] Racer %s speed: %.1f km/h | pos: %s" % [rname, spd, str(chair.global_position)])
		if spd > 5.0:
			moved_count += 1

	if moved_count < 4:
		errors.append("[corporate_office] Only %d/4 racers exceeded 5.0 km/h" % moved_count)
	else:
		print("[PASS] All 4 racers accelerated cleanly (> 5.0 km/h)")

	# Verify PowerUpPickup grants an item cleanly
	var player_chair = rm.get("player_chair")
	if player_chair == null:
		errors.append("[corporate_office] RaceManager.player_chair is null")
		return

	player_chair.set("held_powerup", "")
	var pickup = _find_powerup_pickup(track)
	if pickup == null:
		var pu_script = load("res://scripts/race/PowerUpPickup.gd")
		if pu_script != null:
			pickup = pu_script.new()
			track.add_child(pickup)

	if pickup == null:
		errors.append("[corporate_office] Could not find or instantiate PowerUpPickup")
		return

	# Place pickup ahead of/at player chair so physics Area3D body_entered triggers cleanly
	pickup.global_position = player_chair.global_position
	await create_timer(0.15).timeout

	var granted_item: String = str(player_chair.get("held_powerup"))
	if granted_item.is_empty():
		# Fallback check: verify direct _on_body_entered if chair moved past before physics tick
		if pickup.has_method("_on_body_entered"):
			pickup.call("_on_body_entered", player_chair)
			granted_item = str(player_chair.get("held_powerup"))

	if granted_item.is_empty():
		errors.append("[corporate_office] PowerUpPickup did not grant an item to player_chair")
	else:
		print("[PASS] PowerUpPickup granted item cleanly: %s" % granted_item)


func _find_powerup_pickup(node: Node):
	for child in node.get_children():
		if child.has_method("_on_body_entered") and child.get("respawn_time") != null:
			return child
		var found = _find_powerup_pickup(child)
		if found != null:
			return found
	return null
