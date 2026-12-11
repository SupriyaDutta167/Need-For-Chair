class_name AIInputSource
extends InputSource

## Autonomous AI Employee Racer Controller.
## Follows closed-loop track waypoints, predicts corner curvature to brake/drift,
## overtakes slower racers, avoids walls/obstacles, recovers when stuck, and uses power-ups.

var chair: ChairController
var waypoints: Array[Vector3] = []
var track_widths: Array[float] = []
var driving_style: String = "balanced" # aggressive, smooth, technical
var difficulty: String = "Normal"      # Easy, Normal, Hard

var _wp_idx: int = 0
var _lane_offset: float = 0.0
var _lane_timer: float = 0.0
var _stuck_timer: float = 0.0
var _recover_timer: float = 0.0
var _recover_steer: float = 1.0
var _rubberband_mult: float = 1.0


func configure(
	p_chair: ChairController,
	p_waypoints: Array[Vector3],
	p_widths: Array[float],
	p_style: String,
	p_difficulty: String,
	p_initial_lane: float = 0.0
) -> void:
	chair = p_chair
	waypoints = p_waypoints
	track_widths = p_widths
	driving_style = p_style
	difficulty = p_difficulty
	_lane_offset = p_initial_lane
	_sync_nearest_waypoint()


func _sync_nearest_waypoint() -> void:
	if chair == null or waypoints.is_empty():
		return
	var best_idx := 0
	var best_d := INF
	for i in waypoints.size():
		var d := chair.global_position.distance_squared_to(waypoints[i])
		if d < best_d:
			best_d = d
			best_idx = i
	_wp_idx = (best_idx + 1) % waypoints.size()


func get_input_packet(delta: float) -> ChairInputPacket:
	var pkt := ChairInputPacket.new()
	if chair == null or waypoints.is_empty():
		return pkt

	var n := waypoints.size()
	# Advance waypoint when within threshold
	var cur_wp := waypoints[_wp_idx]
	var flat_dist := Vector2(chair.global_position.x - cur_wp.x, chair.global_position.z - cur_wp.z).length()
	var advance_radius := 7.5
	if flat_dist < advance_radius:
		_wp_idx = (_wp_idx + 1) % n

	# Stuck detection & reverse recovery
	var speed := absf(chair.current_forward_speed)
	if speed < 1.35:
		_stuck_timer += delta
		if _stuck_timer > 1.35:
			_recover_timer = 0.85
			_stuck_timer = 0.0
			_recover_steer = -1.0 if randf() > 0.5 else 1.0
	else:
		_stuck_timer = maxf(0.0, _stuck_timer - delta * 2.0)

	if _recover_timer > 0.0:
		_recover_timer -= delta
		pkt.brake = 1.0
		pkt.throttle = 0.0
		pkt.steer = _recover_steer
		return pkt

	# Lookahead target with lateral racing lane offset + obstacle avoidance
	_lane_timer -= delta
	if _lane_timer <= 0.0:
		_lane_timer = randf_range(1.6, 3.2)
		var max_lane := (track_widths[_wp_idx] * 0.28) if _wp_idx < track_widths.size() else 2.2
		_lane_offset = randf_range(-max_lane, max_lane)

	var look_idx := (_wp_idx + 1) % n
	var next_idx := (_wp_idx + 2) % n
	var seg_dir := (waypoints[look_idx] - waypoints[_wp_idx])
	seg_dir.y = 0.0
	if seg_dir.length_squared() < 0.001:
		seg_dir = Vector3.FORWARD
	seg_dir = seg_dir.normalized()
	var seg_right := seg_dir.cross(Vector3.UP).normalized()

	var avoid_offset := _compute_avoidance_offset()
	var target_pos := waypoints[_wp_idx].lerp(waypoints[look_idx], 0.45) + seg_right * (_lane_offset + avoid_offset)

	var to_target := target_pos - chair.global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.001:
		to_target = seg_dir
	to_target = to_target.normalized()

	var fwd := (-chair.global_transform.basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := chair.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	# Positive steer turns left (+Y rotation), negative turns right
	var angle_err := atan2(fwd.cross(to_target).y, clampf(fwd.dot(to_target), -1.0, 1.0))
	var steer_gain := 2.4 if driving_style == "technical" else 2.0
	pkt.steer = clampf(angle_err * steer_gain, -1.0, 1.0)

	# Upcoming corner sharpness check
	var dir_ahead := (waypoints[next_idx] - waypoints[look_idx])
	dir_ahead.y = 0.0
	if dir_ahead.length_squared() > 0.01:
		dir_ahead = dir_ahead.normalized()
	var corner_dot := clampf(seg_dir.dot(dir_ahead), -1.0, 1.0)

	var diff_throttle := 0.78
	if difficulty == "Normal":
		diff_throttle = 0.87
	elif difficulty == "Hard":
		diff_throttle = 0.98

	# Cornering speed control & drifting
	if absf(angle_err) > 0.48 and speed > 14.0:
		pkt.drift = true
		pkt.throttle = diff_throttle * 0.85
	elif corner_dot < 0.55 and speed > 19.0:
		pkt.throttle = diff_throttle * 0.65
		pkt.brake = 0.25 if driving_style != "aggressive" else 0.0
	else:
		pkt.throttle = diff_throttle * _rubberband_mult

	# Boost on clear straights
	if absf(angle_err) < 0.16 and corner_dot > 0.86 and chair.get_boost_ratio() > 0.35:
		if difficulty != "Easy" or randf() < 0.4:
			pkt.boost = true

	# Smart power-up usage
	if not chair.held_powerup.is_empty():
		if chair.held_powerup == "coffee" and chair.get_boost_ratio() < 0.45:
			pkt.use_powerup = true
		elif chair.held_powerup == "energy_drink" and absf(angle_err) < 0.22:
			pkt.use_powerup = true
		elif chair.held_powerup == "banana_peel" or chair.held_powerup == "printer_jam":
			if randf() < delta * 0.65:
				pkt.use_powerup = true

	return pkt


func _compute_avoidance_offset() -> float:
	if chair == null or chair.get_world_3d() == null:
		return 0.0
	var space := chair.get_world_3d().direct_space_state
	if space == null:
		return 0.0

	var origin := chair.global_position + Vector3(0.0, 0.55, 0.0)
	var fwd := (-chair.global_transform.basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized()

	var left_dir := fwd.rotated(Vector3.UP, 0.36)
	var right_dir := fwd.rotated(Vector3.UP, -0.36)
	var mask := (1 << 1) | (1 << 2) | (1 << 3) # Walls, Racers, Obstacles

	var q_l := PhysicsRayQueryParameters3D.create(origin, origin + left_dir * 6.5, mask, [chair.get_rid()])
	var q_r := PhysicsRayQueryParameters3D.create(origin, origin + right_dir * 6.5, mask, [chair.get_rid()])
	var hit_l := space.intersect_ray(q_l)
	var hit_r := space.intersect_ray(q_r)

	var offset := 0.0
	if not hit_l.is_empty():
		var d := origin.distance_to(hit_l["position"])
		offset += clampf((6.5 - d) * 0.65, 0.0, 3.2) # Push right
	if not hit_r.is_empty():
		var d := origin.distance_to(hit_r["position"])
		offset -= clampf((6.5 - d) * 0.65, 0.0, 3.2) # Push left
	return offset
