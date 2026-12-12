class_name ChairController
extends CharacterBody3D

## Arcade Office-Chair Vehicle Physics Controller.
## Consumes ChairInputPacket from any InputSource (PlayerInputSource, AIInputSource, or future NetworkInputSource).
## Supports acceleration, braking, reverse, drifting, boost, jumps, airborne control, collisions, and power-ups.

signal collision_impact(strength: float, world_pos: Vector3)
signal powerup_changed(powerup_id: String)
signal boost_pad_triggered

@export_group("Arcade Handling")
@export var max_speed: float = 27.0
@export var acceleration: float = 19.5
@export var brake_deceleration: float = 28.0
@export var reverse_speed: float = 10.5
@export var coast_drag: float = 5.5
@export var steer_rate: float = 2.45
@export var handling_multiplier: float = 1.0
@export var drift_factor: float = 1.0
@export var normal_lateral_grip: float = 10.5
@export var drift_lateral_grip: float = 2.9
@export var gravity_force: float = 25.0
@export var jump_velocity: float = 9.2

@export_group("Boost")
@export var boost_capacity: float = 90.0
@export var boost_power: float = 10.5
@export var boost_burn_rate: float = 28.0
@export var passive_boost_regen: float = 3.5
@export var drift_boost_regen: float = 16.0

var participant_id: String = "local_player"
var display_name: String = "Racer"
var is_local_player: bool = true
var race_controls_enabled: bool = false

var input_source: InputSource
var visual: ChairVisual
var _floor_ray: RayCast3D
var _drift_sparks: GPUParticles3D

var boost_energy: float = 90.0
var is_drifting: bool = false
var is_boosting: bool = false
var held_powerup: String = "" # "", "energy_drink", "coffee", "banana_peel", "printer_jam"

var _energy_drink_timer: float = 0.0
var _banana_slip_timer: float = 0.0
var _printer_jam_timer: float = 0.0
var _boost_pad_timer: float = 0.0
var _coyote_timer: float = 0.0
var _suspension_offset: float = 0.0
var _suspension_vel: float = 0.0
var _was_grounded: bool = true
var _collision_cooldown: float = 0.0
var _last_safe_pos: Vector3 = Vector3.ZERO
var _last_safe_basis: Basis = Basis.IDENTITY

# Telemetry exposed for Camera / HUD / AI
var current_forward_speed: float = 0.0
var current_lateral_speed: float = 0.0
var current_steer: float = 0.0


func _ready() -> void:
	collision_layer = 1 << 2 # Layer 3: Racers
	collision_mask = (1 << 0) | (1 << 1) | (1 << 2) | (1 << 3) # TrackFloor, TrackWalls, Racers, Obstacles
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35
	up_direction = Vector3.UP

	_ensure_nodes()
	_last_safe_pos = global_position
	_last_safe_basis = global_transform.basis


func _ensure_nodes() -> void:
	if get_node_or_null("BodyCollider") == null:
		var col := CollisionShape3D.new()
		col.name = "BodyCollider"
		var cap := CapsuleShape3D.new()
		cap.radius = 0.44
		cap.height = 1.38
		col.shape = cap
		col.position = Vector3(0.0, 0.72, 0.0)
		add_child(col)

	if get_node_or_null("FloorRay") == null:
		_floor_ray = RayCast3D.new()
		_floor_ray.name = "FloorRay"
		_floor_ray.position = Vector3(0.0, 0.45, 0.0)
		_floor_ray.target_position = Vector3(0.0, -0.95, 0.0)
		_floor_ray.collision_mask = 1 << 0
		add_child(_floor_ray)
	else:
		_floor_ray = get_node("FloorRay")

	if get_node_or_null("ChairVisual") == null:
		visual = ChairVisual.new()
		visual.name = "ChairVisual"
		add_child(visual)
	else:
		visual = get_node("ChairVisual")

	if get_node_or_null("DriftSparks") == null:
		_setup_drift_sparks()
	else:
		_drift_sparks = get_node("DriftSparks")


func _setup_drift_sparks() -> void:
	_drift_sparks = GPUParticles3D.new()
	_drift_sparks.name = "DriftSparks"
	_drift_sparks.position = Vector3(0.0, 0.08, 0.25)
	_drift_sparks.amount = 22
	_drift_sparks.lifetime = 0.35
	_drift_sparks.emitting = false

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.4, 1.0)
	pm.spread = 38.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 6.5
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	_drift_sparks.process_material = pm

	var quad := BoxMesh.new()
	quad.size = Vector3(0.045, 0.045, 0.09)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.72, 0.22)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.55, 0.12)
	spark_mat.emission_energy_multiplier = 3.2
	quad.material = spark_mat
	_drift_sparks.draw_pass_1 = quad
	add_child(_drift_sparks)


func setup_racer(spec: SessionManager.ParticipantSpec) -> void:
	_ensure_nodes()
	participant_id = spec.participant_id
	display_name = spec.display_name
	is_local_player = spec.is_local_player

	var stats := ChairCatalog.compute_effective_stats(spec.chair_id, spec.upgrades, spec.wheel_id)
	max_speed = float(stats["max_speed"])
	acceleration = float(stats["acceleration"])
	handling_multiplier = float(stats["handling"])
	drift_factor = float(stats["drift_factor"])
	boost_capacity = float(stats["boost_capacity"])
	boost_power = float(stats["boost_power"])
	boost_energy = boost_capacity

	visual.configure(spec.chair_id, spec.paint_id, spec.wheel_id, spec.shirt_color, spec.tie_color, spec.is_local_player, spec.appearance_id)

	if not spec.is_local_player and get_node_or_null("NameTag") == null:
		var tag := Label3D.new()
		tag.name = "NameTag"
		tag.text = spec.display_name.split(" (")[0]
		tag.position = Vector3(0.0, 1.85, 0.0)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 38
		tag.outline_size = 8
		tag.modulate = Color(1.0, 0.78, 0.22)
		tag.no_depth_test = false
		tag.pixel_size = 0.008
		add_child(tag)


func set_input_source(src: InputSource) -> void:
	if input_source != null and input_source.get_parent() == self:
		input_source.queue_free()
	input_source = src
	if input_source != null and input_source.get_parent() == null:
		add_child(input_source)


func set_safe_transform(xf: Transform3D) -> void:
	global_transform = xf
	velocity = Vector3.ZERO
	_last_safe_pos = xf.origin
	_last_safe_basis = xf.basis


func _physics_process(delta: float) -> void:
	_collision_cooldown = maxf(0.0, _collision_cooldown - delta)
	_energy_drink_timer = maxf(0.0, _energy_drink_timer - delta)
	_banana_slip_timer = maxf(0.0, _banana_slip_timer - delta)
	_printer_jam_timer = maxf(0.0, _printer_jam_timer - delta)
	_boost_pad_timer = maxf(0.0, _boost_pad_timer - delta)

	var pkt := ChairInputPacket.new()
	if race_controls_enabled and input_source != null:
		pkt = input_source.get_input_packet(delta)

	var grounded := is_on_floor() or (_floor_ray != null and _floor_ray.is_colliding() and velocity.y <= 0.5)
	if grounded:
		_coyote_timer = 0.11
		_last_safe_pos = global_position
		_last_safe_basis = global_transform.basis
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	# Landing suspension compression
	if grounded and not _was_grounded and velocity.y < -3.0:
		_suspension_vel -= clampf(absf(velocity.y) * 0.16, 0.0, 0.9)
		if is_local_player:
			AudioManager.play_sfx("collision", 0.35, 0.85)
	_was_grounded = grounded

	# Spring-damper suspension
	_suspension_vel += (-_suspension_offset * 140.0 - _suspension_vel * 14.0) * delta
	_suspension_offset = clampf(_suspension_offset + _suspension_vel * delta, -0.09, 0.06)

	# Forward & right vectors in horizontal plane
	var forward := -global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		forward = Vector3.FORWARD
	forward = forward.normalized()

	var right := global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	var fwd_spd := horiz_vel.dot(forward)
	var lat_spd := horiz_vel.dot(right)

	# Jump
	if pkt.jump and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		grounded = false
		_suspension_vel += 0.55
		if is_local_player:
			AudioManager.play_sfx("jump", 0.75, 1.0)

	# Power-up activation
	if pkt.use_powerup and not held_powerup.is_empty():
		_activate_powerup()

	# Boost logic
	var wants_boost := pkt.boost and boost_energy > 4.0 and pkt.brake < 0.3
	if _energy_drink_timer > 0.0 or _boost_pad_timer > 0.0:
		is_boosting = true
	elif wants_boost:
		is_boosting = true
		boost_energy = maxf(0.0, boost_energy - boost_burn_rate * delta)
	else:
		is_boosting = false

	# Drifting
	is_drifting = grounded and pkt.drift and absf(fwd_spd) > 7.5 and absf(pkt.steer) > 0.15
	if is_drifting:
		boost_energy = minf(boost_capacity, boost_energy + drift_boost_regen * delta)
	elif not is_boosting:
		boost_energy = minf(boost_capacity, boost_energy + passive_boost_regen * delta)

	# Effective top speed & acceleration
	var eff_max_speed := max_speed
	var eff_accel := acceleration
	if is_boosting:
		eff_max_speed *= 1.28
		eff_accel += boost_power
	if _energy_drink_timer > 0.0:
		eff_max_speed *= 1.12
		eff_accel *= 1.25
	if _printer_jam_timer > 0.0:
		eff_max_speed *= 0.52
		eff_accel *= 0.55

	# Steering
	var speed_steer_curve := clampf(absf(fwd_spd) / 6.5, 0.25, 1.0)
	var steer_sign := 1.0 if fwd_spd >= -0.5 else -1.0
	var drift_turn_bonus := 1.32 * drift_factor if is_drifting else 1.0
	var air_control := 0.55 if not grounded else 1.0
	var slip_wobble := sin(Time.get_ticks_msec() * 0.025) * 0.9 if _banana_slip_timer > 0.0 else 0.0

	var target_yaw_rate := (pkt.steer * steer_rate * handling_multiplier * drift_turn_bonus * speed_steer_curve * steer_sign * air_control) + slip_wobble
	rotate_y(target_yaw_rate * delta)
	current_steer = pkt.steer

	# Recompute basis after yaw rotation
	forward = (-global_transform.basis.z)
	forward.y = 0.0
	forward = forward.normalized()
	right = global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	# Longitudinal thrust
	if grounded:
		if pkt.throttle > 0.01 or is_boosting:
			var throttle_amt := 1.0 if is_boosting else pkt.throttle
			fwd_spd += eff_accel * throttle_amt * delta
		elif pkt.brake > 0.01:
			if fwd_spd > 0.8:
				fwd_spd = maxf(0.0, fwd_spd - brake_deceleration * pkt.brake * delta)
			else:
				fwd_spd -= acceleration * 0.72 * pkt.brake * delta
		else:
			fwd_spd = move_toward(fwd_spd, 0.0, coast_drag * delta)

		fwd_spd = clampf(fwd_spd, -reverse_speed, eff_max_speed)
	else:
		# Slight air drag
		fwd_spd = move_toward(fwd_spd, 0.0, 1.2 * delta)

	# Lateral traction (drifting reduces grip so tail swings out smoothly)
	var lat_grip := drift_lateral_grip if is_drifting else normal_lateral_grip
	if _banana_slip_timer > 0.0:
		lat_grip *= 0.22
	elif not grounded:
		lat_grip *= 0.25
	lat_spd = move_toward(lat_spd, 0.0, lat_grip * handling_multiplier * delta)

	# Recombine horizontal velocity
	var new_horiz := forward * fwd_spd + right * lat_spd
	velocity.x = new_horiz.x
	velocity.z = new_horiz.z

	# Gravity
	if not is_on_floor():
		velocity.y -= gravity_force * delta
	elif velocity.y < 0.0:
		velocity.y = -0.5

	# Align chair pitch/roll gently to floor slope when grounded
	_align_to_floor(delta, grounded)

	var pre_vel := velocity
	move_and_slide()
	_handle_collisions(pre_vel)

	current_forward_speed = fwd_spd
	current_lateral_speed = lat_spd

	# Update visuals & particles
	if _drift_sparks != null:
		_drift_sparks.emitting = is_drifting and grounded
	if visual != null:
		visual.update_visuals(
			delta,
			fwd_spd,
			max_speed,
			pkt.steer,
			lat_spd,
			is_drifting,
			is_boosting,
			grounded,
			_suspension_offset
		)

	if is_local_player:
		var drift_audio := clampf(absf(lat_spd) / 6.0, 0.0, 1.0) if (is_drifting or absf(lat_spd) > 3.2) else 0.0
		AudioManager.update_chair_audio(absf(fwd_spd) / maxf(max_speed, 1.0), grounded, drift_audio, is_boosting)

	# Safety recovery if chair somehow falls out of world
	if global_position.y < -15.0:
		global_position = _last_safe_pos + Vector3(0.0, 1.5, 0.0)
		velocity = Vector3.ZERO


func _align_to_floor(delta: float, grounded: bool) -> void:
	var target_up := Vector3.UP
	if grounded and _floor_ray != null and _floor_ray.is_colliding():
		var n := _floor_ray.get_collision_normal()
		if n.y > 0.55:
			target_up = n

	var cur_up := global_transform.basis.y.normalized()
	var blended_up := cur_up.lerp(target_up, minf(1.0, delta * 10.0)).normalized()
	var fwd := (-global_transform.basis.z).slide(blended_up).normalized()
	if fwd.length_squared() < 0.001:
		fwd = Vector3.FORWARD
	var right := fwd.cross(blended_up).normalized()
	global_transform.basis = Basis(right, blended_up, -fwd).orthonormalized()


func _handle_collisions(pre_vel: Vector3) -> void:
	var count := get_slide_collision_count()
	for i in count:
		var col := get_slide_collision(i)
		var normal := col.get_normal()
		if normal.y > 0.65:
			continue # Floor contact, not a wall/racer impact

		var impact_speed := -pre_vel.dot(normal)
		if impact_speed > 3.2 and _collision_cooldown <= 0.0:
			_collision_cooldown = 0.22
			var strength := clampf(impact_speed / 22.0, 0.15, 1.0)
			# Arcade bounce off walls & other racers
			var bounce := normal * maxf(impact_speed * 0.45, 3.5)
			velocity.x = pre_vel.x * 0.68 + bounce.x
			velocity.z = pre_vel.z * 0.68 + bounce.z
			_suspension_vel -= 0.65 * strength

			if visual != null:
				visual.trigger_collision_flinch()
			collision_impact.emit(strength, col.get_position())
			if is_local_player:
				AudioManager.play_sfx("collision", clampf(strength * 1.1, 0.3, 1.0), randf_range(0.92, 1.08))
			break


func get_speed_kmh() -> float:
	return absf(current_forward_speed) * 4.8


func get_boost_ratio() -> float:
	return clampf(boost_energy / maxf(boost_capacity, 1.0), 0.0, 1.0)


func give_powerup(powerup_id: String) -> void:
	held_powerup = powerup_id
	powerup_changed.emit(held_powerup)
	if is_local_player:
		AudioManager.play_sfx("powerup", 0.85, 1.05)


func _activate_powerup() -> void:
	var item := held_powerup
	held_powerup = ""
	powerup_changed.emit("")

	match item:
		"energy_drink":
			_energy_drink_timer = 3.5
			boost_energy = minf(boost_capacity, boost_energy + 35.0)
			if is_local_player:
				AudioManager.play_sfx("powerup", 0.9, 1.25)
		"coffee":
			boost_energy = boost_capacity
			_boost_pad_timer = maxf(_boost_pad_timer, 1.4)
			if is_local_player:
				AudioManager.play_sfx("powerup", 0.85, 1.15)
		"banana_peel":
			_spawn_deployed_hazard("banana_peel")
		"printer_jam":
			_spawn_deployed_hazard("printer_jam")


func _spawn_deployed_hazard(hazard_type: String) -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var hazard := DeployedObstacle.new()
	var back_dir := global_transform.basis.z
	back_dir.y = 0.0
	back_dir = back_dir.normalized()
	hazard.hazard_type = hazard_type
	hazard.owner_id = participant_id
	parent_node.add_child(hazard)
	hazard.global_position = global_position + back_dir * 1.8 + Vector3(0.0, 0.15, 0.0)
	hazard.rotation.y = rotation.y
	if is_local_player:
		AudioManager.play_sfx("ui_click", 0.7, 0.75)


func apply_boost_pad() -> void:
	_boost_pad_timer = 1.6
	boost_energy = minf(boost_capacity, boost_energy + 25.0)
	var fwd := (-global_transform.basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized()
	velocity += fwd * 9.5
	boost_pad_triggered.emit()
	if is_local_player:
		AudioManager.play_sfx("powerup", 0.75, 1.35)


func apply_banana_slip() -> void:
	_banana_slip_timer = 1.6
	velocity.x *= 0.78
	velocity.z *= 0.78
	if visual != null:
		visual.trigger_collision_flinch()
	if is_local_player:
		AudioManager.play_sfx("collision", 0.55, 1.3)


func apply_printer_jam_hit() -> void:
	_printer_jam_timer = 2.0
	velocity.x *= 0.48
	velocity.z *= 0.48
	if visual != null:
		visual.trigger_collision_flinch()
	collision_impact.emit(0.65, global_position)
	if is_local_player:
		AudioManager.play_sfx("collision", 0.85, 0.8)
