class_name RaceManager
extends Node

## Core Race Orchestrator.
## Decoupled from input implementation (local player, AI, or future Phase 2 remote network racers).
## Manages countdown, checkpoints, laps, live standings, wrong-way detection, and results.

signal phase_changed(new_phase: String)
signal countdown_tick(label_text: String)
signal standings_updated(standings: Array[Dictionary])
signal player_lap_updated(current_lap: int, total_laps: int)
signal wrong_way_changed(is_wrong_way: bool)
signal race_finished(summary: Dictionary)

class RacerState extends RefCounted:
	var spec: SessionManager.ParticipantSpec
	var chair: ChairController
	var current_lap: int = 1
	var next_checkpoint: int = 1
	var checkpoints_passed_this_lap: int = 0
	var finished: bool = false
	var finish_time: float = -1.0
	var lap_start_time: float = 0.0
	var best_lap_time: float = -1.0
	var total_progress: float = 0.0
	var rank: int = 1
	var is_wrong_way: bool = false

var track: TrackCourse
var camera: RacingCamera
var player_chair: ChairController
var player_input: PlayerInputSource

var race_mode: String = "CAREER"
var track_id: String = "corporate_office"
var difficulty: String = "Normal"
var total_laps: int = 1

var phase: String = "INTRO" # INTRO, COUNTDOWN, RACING, FINISHED
var race_elapsed: float = 0.0
var _phase_timer: float = 0.0
var _countdown_step: int = -1
var _standings_timer: float = 0.0

var racer_states: Array[RacerState] = []
var _state_by_chair_id: Dictionary = {}


func initialize_race(
	p_track: TrackCourse,
	p_camera: RacingCamera,
	p_mode: String,
	p_track_id: String,
	p_difficulty: String,
	p_lap_override: int = 0
) -> void:
	track = p_track
	camera = p_camera
	race_mode = p_mode
	track_id = p_track_id
	difficulty = p_difficulty

	var track_info := TrackCatalog.get_track(track_id)
	if p_lap_override > 0:
		total_laps = p_lap_override
	else:
		total_laps = int(track_info.get("laps", 2))
	if race_mode == "TIME_TRIAL" or race_mode == "PRACTICE":
		total_laps = maxi(total_laps, 2)

	_connect_checkpoints()
	_spawn_racers()

	GraphicsManager.apply_to_scene(track.world_env, track.dir_light, camera, track.probes_root)
	AudioManager.start_music(true)
	AudioManager.start_race_loops()

	if race_mode == "PRACTICE":
		_start_racing_immediately()
	else:
		_enter_phase("INTRO")


func _connect_checkpoints() -> void:
	for cp in track.checkpoints:
		cp.body_entered.connect(_on_checkpoint_body_entered.bind(cp))


func _spawn_racers() -> void:
	racer_states.clear()
	_state_by_chair_id.clear()

	var specs := SessionManager.build_local_participants(race_mode, track_id, difficulty)
	for i in specs.size():
		var spec := specs[i]
		var chair := ChairController.new()
		chair.name = "Racer_%s" % spec.participant_id
		add_child(chair)
		chair.setup_racer(spec)

		var slot_idx := clampi(spec.grid_slot, 0, track.grid_transforms.size() - 1)
		chair.set_safe_transform(track.grid_transforms[slot_idx])
		chair.race_controls_enabled = false

		if spec.is_local_player:
			player_chair = chair
			player_input = PlayerInputSource.new()
			player_input.name = "PlayerInput"
			chair.set_input_source(player_input)
			if camera != null:
				camera.set_target(chair)
		elif spec.is_ai:
			var ai := AIInputSource.new()
			ai.name = "AIInput"
			chair.set_input_source(ai)
			var lane := -1.6 if (i % 2 == 0) else 1.6
			ai.configure(chair, track.waypoints, track.track_widths, spec.ai_style, difficulty, lane)

		var st := RacerState.new()
		st.spec = spec
		st.chair = chair
		st.current_lap = 1
		st.next_checkpoint = 1 % track.checkpoints.size()
		st.rank = i + 1
		racer_states.append(st)
		_state_by_chair_id[chair.participant_id] = st


func skip_intro() -> void:
	if phase == "INTRO":
		_enter_phase("COUNTDOWN")


func _start_racing_immediately() -> void:
	_enter_phase("RACING")
	countdown_tick.emit("")


func _enter_phase(new_phase: String) -> void:
	phase = new_phase
	_phase_timer = 0.0
	phase_changed.emit(phase)

	match phase:
		"INTRO":
			if camera != null:
				camera.set_mode(RacingCamera.Mode.INTRO_CINEMATIC)
			_set_all_controls_enabled(false)
		"COUNTDOWN":
			if camera != null:
				camera.set_mode(RacingCamera.Mode.COUNTDOWN)
			_set_all_controls_enabled(false)
			_countdown_step = 4
		"RACING":
			if camera != null:
				camera.set_mode(RacingCamera.Mode.RACING)
			_set_all_controls_enabled(true)
			race_elapsed = 0.0
			for st in racer_states:
				st.lap_start_time = 0.0
		"FINISHED":
			if camera != null:
				camera.set_mode(RacingCamera.Mode.FINISH_CINEMATIC)
			if player_chair != null and player_chair.visual != null:
				player_chair.visual.set_victory_mode(true)
			_set_all_controls_enabled(false)
			AudioManager.play_sfx("finish_fanfare", 0.9, 1.0)
			_finalize_results()


func _set_all_controls_enabled(enabled: bool) -> void:
	for st in racer_states:
		st.chair.race_controls_enabled = enabled


func _process(delta: float) -> void:
	_phase_timer += delta

	if phase == "INTRO":
		if Input.is_action_just_pressed("accelerate") or Input.is_action_just_pressed("drift") or _phase_timer >= 2.6:
			_enter_phase("COUNTDOWN")
		return

	if phase == "COUNTDOWN":
		var remaining := 3.0 - _phase_timer
		var step := int(ceilf(remaining))
		if step != _countdown_step and step >= 1 and step <= 3:
			_countdown_step = step
			countdown_tick.emit(str(step))
			AudioManager.play_sfx("countdown_beep", 0.75, 1.0)
		elif _phase_timer >= 3.0:
			countdown_tick.emit("GO!")
			AudioManager.play_sfx("countdown_go", 0.9, 1.0)
			_enter_phase("RACING")
		return

	if phase == "RACING":
		race_elapsed += delta
		_standings_timer += delta
		if _standings_timer >= 0.08:
			_standings_timer = 0.0
			_update_standings()
			_check_player_wrong_way()


func _on_checkpoint_body_entered(body: Node3D, cp: Area3D) -> void:
	if phase != "RACING" or not (body is ChairController):
		return
	var chair := body as ChairController
	if not _state_by_chair_id.has(chair.participant_id):
		return
	var st: RacerState = _state_by_chair_id[chair.participant_id]
	if st.finished:
		return

	var cp_idx := int(cp.get_meta("checkpoint_index", 0))
	var cp_count := track.checkpoints.size()

	# Allow passing expected checkpoint (or next one if missed slightly)
	if cp_idx == st.next_checkpoint:
		st.checkpoints_passed_this_lap += 1
		st.next_checkpoint = (cp_idx + 1) % cp_count

		# Crossed Start/Finish line (checkpoint 0) after passing all checkpoints of the lap
		if cp_idx == 0 and st.checkpoints_passed_this_lap >= cp_count:
			var lap_time := race_elapsed - st.lap_start_time
			if st.best_lap_time < 0.0 or lap_time < st.best_lap_time:
				st.best_lap_time = lap_time
			st.lap_start_time = race_elapsed
			st.checkpoints_passed_this_lap = 0

			if st.current_lap >= total_laps:
				st.finished = true
				st.finish_time = race_elapsed
				if st.spec.is_local_player:
					_update_standings()
					_enter_phase("FINISHED")
			else:
				st.current_lap += 1
				if st.spec.is_local_player:
					player_lap_updated.emit(st.current_lap, total_laps)
					AudioManager.play_sfx("powerup", 0.65, 1.15)


func _update_standings() -> void:
	var cp_count := maxi(1, track.checkpoints.size())
	for st in racer_states:
		if st.finished:
			st.total_progress = 100000.0 - st.finish_time
		else:
			var next_cp_pos := track.checkpoints[st.next_checkpoint].global_position
			var dist := st.chair.global_position.distance_to(next_cp_pos)
			var cp_score := float(st.checkpoints_passed_this_lap)
			st.total_progress = float(st.current_lap) * 1000.0 + cp_score * 10.0 - dist * 0.05

	var sorted := racer_states.duplicate()
	sorted.sort_custom(func(a: RacerState, b: RacerState) -> bool:
		return a.total_progress > b.total_progress
	)

	var out: Array[Dictionary] = []
	for i in sorted.size():
		sorted[i].rank = i + 1
		out.append({
			"rank": i + 1,
			"id": sorted[i].spec.participant_id,
			"name": sorted[i].spec.display_name,
			"chair_id": sorted[i].spec.chair_id,
			"is_player": sorted[i].spec.is_local_player,
			"lap": sorted[i].current_lap,
			"finished": sorted[i].finished,
			"finish_time": sorted[i].finish_time,
			"best_lap": sorted[i].best_lap_time,
		})
	standings_updated.emit(out)


func _check_player_wrong_way() -> void:
	if player_chair == null or track.waypoints.is_empty():
		return
	var wp_idx := track.find_nearest_waypoint(player_chair.global_position)
	var track_dir := track.get_waypoint_direction(wp_idx)
	var chair_fwd := (-player_chair.global_transform.basis.z)
	chair_fwd.y = 0.0
	chair_fwd = chair_fwd.normalized()

	var is_wrong := chair_fwd.dot(track_dir) < -0.35 and absf(player_chair.current_forward_speed) > 4.0
	var st: RacerState = _state_by_chair_id.get(player_chair.participant_id, null)
	if st != null and st.is_wrong_way != is_wrong:
		st.is_wrong_way = is_wrong
		wrong_way_changed.emit(is_wrong)


func _finalize_results() -> void:
	var sorted := racer_states.duplicate()
	sorted.sort_custom(func(a: RacerState, b: RacerState) -> bool:
		return a.total_progress > b.total_progress
	)

	var player_rank := 1
	var player_time := race_elapsed
	var player_best_lap := -1.0

	var results_list: Array[Dictionary] = []
	for i in sorted.size():
		var st: RacerState = sorted[i]
		var est_time := st.finish_time
		if est_time < 0.0:
			# Estimate AI finish time if player finished ahead
			var progress_gap := maxf(1.0, (float(total_laps) * 1000.0 - st.total_progress) * 0.015)
			est_time = race_elapsed + progress_gap + float(i) * 0.45

		if st.spec.is_local_player:
			player_rank = i + 1
			player_time = est_time
			player_best_lap = st.best_lap_time if st.best_lap_time > 0.0 else est_time / float(total_laps)

		results_list.append({
			"rank": i + 1,
			"name": st.spec.display_name,
			"chair_name": ChairCatalog.get_chair(st.spec.chair_id).get("display_name", "Chair"),
			"time": est_time,
			"is_player": st.spec.is_local_player,
		})

	var credits_earned := 0
	if race_mode != "PRACTICE":
		credits_earned = ProgressionManager.record_race_result(
			track_id,
			player_rank,
			player_time,
			player_best_lap,
			race_mode == "CAREER"
		)

	var summary := {
		"mode": race_mode,
		"track_id": track_id,
		"player_rank": player_rank,
		"total_racers": sorted.size(),
		"player_time": player_time,
		"best_lap": player_best_lap,
		"credits_earned": credits_earned,
		"standings": results_list,
	}
	GameManager.last_race_summary = summary
	race_finished.emit(summary)


static func format_time(sec: float) -> String:
	if sec < 0.0:
		return "--:--.--"
	var mins := int(sec / 60.0)
	var rem := fmod(sec, 60.0)
	var whole_sec := int(rem)
	var hundredths := int(floor((rem - float(whole_sec)) * 100.0))
	return "%02d:%02d.%02d" % [mins, whole_sec, hundredths]
