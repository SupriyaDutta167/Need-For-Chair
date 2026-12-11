class_name RacingCamera
extends Camera3D

## Cinematic NFS-inspired Third-Person Racing Camera.
## Supports pre-race intro flyby, dynamic chase with speed-based FOV, drift angle,
## collision trauma shake, wall collision avoidance, and finish-line orbit.

enum Mode {
	INTRO_CINEMATIC,
	COUNTDOWN,
	RACING,
	FINISH_CINEMATIC,
}

@export var follow_distance: float = 4.6
@export var follow_height: float = 2.05
@export var look_ahead_height: float = 1.15
@export var base_fov: float = 65.0
@export var max_speed_fov: float = 84.0
@export var position_damping: float = 10.0
@export var rotation_damping: float = 9.0

var target: ChairController
var mode: Mode = Mode.INTRO_CINEMATIC

var _shake_trauma: float = 0.0
var _cinematic_time: float = 0.0
var _current_fov: float = 65.0
var _drift_yaw_offset: float = 0.0
var _smooth_look_target: Vector3 = Vector3.ZERO


func _ready() -> void:
	fov = base_fov
	_current_fov = base_fov
	near = 0.15
	far = 220.0


func set_target(chair: ChairController) -> void:
	if target != null and target.collision_impact.is_connected(_on_target_collision):
		target.collision_impact.disconnect(_on_target_collision)
	target = chair
	if target != null:
		target.collision_impact.connect(_on_target_collision)
		_smooth_look_target = target.global_position + Vector3(0.0, look_ahead_height, 0.0)


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_cinematic_time = 0.0


func add_shake(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)


func _on_target_collision(strength: float, _pos: Vector3) -> void:
	add_shake(clampf(strength * 0.78, 0.18, 0.9))


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return

	_cinematic_time += delta
	_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.2)

	match mode:
		Mode.INTRO_CINEMATIC:
			_process_intro_cinematic(delta)
		Mode.COUNTDOWN:
			_process_countdown_camera(delta)
		Mode.RACING:
			_process_racing_camera(delta)
		Mode.FINISH_CINEMATIC:
			_process_finish_cinematic(delta)


func _process_intro_cinematic(delta: float) -> void:
	# Sweeping low-angle pan across the grid & player chair
	var angle := -0.85 + _cinematic_time * 0.42
	var offset := Vector3(sin(angle) * 6.2, 2.1 + sin(_cinematic_time * 0.9) * 0.35, cos(angle) * 6.2)
	var desired_pos := target.global_position + target.global_transform.basis * offset
	global_position = global_position.lerp(desired_pos, minf(1.0, delta * 5.0)) if _cinematic_time > 0.05 else desired_pos
	var look_pt := target.global_position + Vector3(0.0, 1.0, 0.0)
	look_at(look_pt, Vector3.UP)
	fov = lerpf(fov, 56.0, delta * 4.0)


func _process_countdown_camera(delta: float) -> void:
	var fwd := (-target.global_transform.basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var desired_pos := target.global_position - fwd * (follow_distance * 0.92) + Vector3(0.0, follow_height * 0.92, 0.0)
	desired_pos = _avoid_wall_collision(target.global_position + Vector3(0.0, 1.0, 0.0), desired_pos)
	global_position = global_position.lerp(desired_pos, minf(1.0, delta * 6.0))
	var look_pt := target.global_position + fwd * 3.0 + Vector3(0.0, look_ahead_height, 0.0)
	_smooth_look_target = _smooth_look_target.lerp(look_pt, minf(1.0, delta * 8.0))
	look_at(_smooth_look_target, Vector3.UP)
	fov = lerpf(fov, base_fov, minf(1.0, delta * 5.0))


func _process_racing_camera(delta: float) -> void:
	var fwd := (-target.global_transform.basis.z)
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()

	var speed_ratio := clampf(absf(target.current_forward_speed) / maxf(target.max_speed, 1.0), 0.0, 1.35)
	var boost_extra := 1.0 if target.is_boosting else 0.0

	# Dynamic distance & FOV
	var target_dist := follow_distance + speed_ratio * 0.85 + boost_extra * 0.65
	var target_height := follow_height + speed_ratio * 0.18 - boost_extra * 0.14
	var target_fov := lerpf(base_fov, max_speed_fov, clampf(speed_ratio * 0.78 + boost_extra * 0.28, 0.0, 1.0))
	_current_fov = lerpf(_current_fov, target_fov, minf(1.0, delta * 6.5))
	fov = _current_fov

	# Drift camera swing
	var desired_yaw := -target.current_steer * (0.24 if target.is_drifting else 0.09)
	_drift_yaw_offset = lerpf(_drift_yaw_offset, desired_yaw, minf(1.0, delta * 6.0))
	var rotated_fwd := fwd.rotated(Vector3.UP, _drift_yaw_offset)

	var desired_pos := target.global_position - rotated_fwd * target_dist + Vector3(0.0, target_height, 0.0)
	var pivot := target.global_position + Vector3(0.0, 1.15, 0.0)
	desired_pos = _avoid_wall_collision(pivot, desired_pos)

	global_position = global_position.lerp(desired_pos, minf(1.0, delta * position_damping))

	var look_pt := target.global_position + fwd * (3.2 + speed_ratio * 2.2) + Vector3(0.0, look_ahead_height, 0.0)
	_smooth_look_target = _smooth_look_target.lerp(look_pt, minf(1.0, delta * rotation_damping))
	look_at(_smooth_look_target, Vector3.UP)

	# Subtle drift roll + collision shake
	var drift_roll := -target.current_steer * (0.045 if target.is_drifting else 0.015) * minf(1.0, speed_ratio)
	var shake_sq := _shake_trauma * _shake_trauma
	if shake_sq > 0.001:
		h_offset = (randf() * 2.0 - 1.0) * 0.24 * shake_sq
		v_offset = (randf() * 2.0 - 1.0) * 0.20 * shake_sq
		rotation.z += drift_roll + (randf() * 2.0 - 1.0) * 0.04 * shake_sq
	else:
		h_offset = 0.0
		v_offset = 0.0
		rotation.z += drift_roll


func _process_finish_cinematic(delta: float) -> void:
	var orbit_angle := _cinematic_time * 0.75
	var offset := Vector3(sin(orbit_angle) * 4.8, 1.85, cos(orbit_angle) * 4.8)
	var desired_pos := target.global_position + offset
	desired_pos = _avoid_wall_collision(target.global_position + Vector3(0.0, 1.0, 0.0), desired_pos)
	global_position = global_position.lerp(desired_pos, minf(1.0, delta * 4.5))
	look_at(target.global_position + Vector3(0.0, 0.95, 0.0), Vector3.UP)
	fov = lerpf(fov, 58.0, delta * 4.0)


func _avoid_wall_collision(from_pt: Vector3, to_pt: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	if space == null:
		return to_pt
	var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt, (1 << 0) | (1 << 1))
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		var hit_norm: Vector3 = hit["normal"]
		return hit_pos + hit_norm * 0.42
	return to_pt
