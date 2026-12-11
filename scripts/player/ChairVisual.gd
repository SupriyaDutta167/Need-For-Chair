class_name ChairVisual
extends Node3D

## Procedural high-detail 3D Office Chair + Employee Driver rig.
## Handles chair tier geometry, wheel types, custom paint, caster swivel/spin,
## suspension compression, boost flames, and driver leaning/collision/victory animations.

var chair_id: String = "intern_chair"
var paint_color: Color = Color(0.18, 0.22, 0.28)
var accent_color: Color = Color(0.95, 0.55, 0.12)
var wheel_color: Color = Color(0.14, 0.14, 0.16)
var wheel_rim_color: Color = Color(0.45, 0.48, 0.52)
var shirt_color: Color = Color(0.92, 0.94, 0.97)
var tie_color: Color = Color(0.95, 0.45, 0.10)

var _base_group: Node3D
var _suspension_group: Node3D
var _seat_swivel: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D

var _caster_forks: Array[Node3D] = []
var _caster_wheels: Array[Node3D] = []
var _boost_flames: Array[MeshInstance3D] = []
var _boost_light: OmniLight3D
var enable_boost_light: bool = true

var _wheel_spin_angle: float = 0.0
var _anim_time: float = 0.0
var _flinch_timer: float = 0.0
var _victory_mode: bool = false
var _built: bool = false


func configure(
	p_chair_id: String,
	p_paint_id: String,
	p_wheel_id: String,
	p_shirt: Color = Color(0.92, 0.94, 0.97),
	p_tie: Color = Color(0.95, 0.45, 0.10),
	p_enable_boost_light: bool = true
) -> void:
	chair_id = p_chair_id
	var chair_info := ChairCatalog.get_chair(chair_id)
	var wheel_info := ChairCatalog.get_wheel(p_wheel_id)
	paint_color = ChairCatalog.get_paint_color(p_paint_id)
	accent_color = chair_info.get("accent_color", Color(0.95, 0.55, 0.12))
	wheel_color = wheel_info.get("color", Color(0.14, 0.14, 0.16))
	wheel_rim_color = wheel_info.get("rim_color", Color(0.45, 0.48, 0.52))
	shirt_color = p_shirt
	tie_color = p_tie
	enable_boost_light = p_enable_boost_light
	rebuild()


func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	_caster_forks.clear()
	_caster_wheels.clear()
	_boost_flames.clear()
	_boost_light = null

	var info := ChairCatalog.get_chair(chair_id)
	var seat_w := float(info.get("seat_width", 0.50))
	var cushion_h := float(info.get("cushion_thickness", 0.09))
	var back_h := float(info.get("backrest_height", 0.60))
	var arm_style := str(info.get("armrest_style", "basic"))
	var tier := int(info.get("tier", 1))

	var mat_primary := ProceduralMaterials.make_colored_material(paint_color, 0.36, 0.18 if tier < 4 else 0.35)
	var mat_accent := ProceduralMaterials.make_colored_material(accent_color, 0.28, 0.45)
	var mat_metal := ProceduralMaterials.get_material("gold_metal" if tier == 4 else ("brushed_metal" if tier >= 2 else "dark_metal"))
	var mat_dark := ProceduralMaterials.get_material("dark_metal")
	var mat_wheel := ProceduralMaterials.make_colored_material(wheel_color, 0.42, 0.12)
	var mat_rim := ProceduralMaterials.make_colored_material(wheel_rim_color, 0.25, 0.72)

	# 1. Five-Star Base + Swivel Casters
	_base_group = Node3D.new()
	_base_group.name = "BaseGroup"
	add_child(_base_group)

	var hub := _make_cyl(0.065, 0.09, mat_metal, Vector3(0.0, 0.13, 0.0))
	_base_group.add_child(hub)

	for i in 5:
		var angle := (TAU / 5.0) * float(i) + PI * 0.1
		var dir := Vector3(sin(angle), 0.0, cos(angle))
		var leg_len := 0.34
		var leg_holder := Node3D.new()
		leg_holder.position = Vector3(0.0, 0.125, 0.0)
		leg_holder.rotation.y = angle
		_base_group.add_child(leg_holder)

		var leg := _make_box(Vector3(0.048, 0.036, leg_len), mat_metal, Vector3(0.0, -0.02, leg_len * 0.5))
		leg.rotation.x = 0.12
		leg_holder.add_child(leg)

		# Caster fork at tip of leg
		var fork := Node3D.new()
		fork.position = dir * (leg_len * 0.94) + Vector3(0.0, 0.055, 0.0)
		_base_group.add_child(fork)
		_caster_forks.append(fork)

		var stem := _make_cyl(0.014, 0.035, mat_dark, Vector3(0.0, 0.015, 0.0))
		fork.add_child(stem)

		var hood := _make_box(Vector3(0.048, 0.038, 0.052), mat_dark, Vector3(0.0, -0.004, 0.008))
		fork.add_child(hood)

		var wheel_pivot := Node3D.new()
		wheel_pivot.position = Vector3(0.0, -0.016, 0.014)
		fork.add_child(wheel_pivot)
		_caster_wheels.append(wheel_pivot)

		var tire := _make_cyl(0.038, 0.042, mat_wheel, Vector3.ZERO)
		tire.rotation.z = PI * 0.5
		wheel_pivot.add_child(tire)

		var rim := _make_cyl(0.022, 0.045, mat_rim, Vector3.ZERO)
		rim.rotation.z = PI * 0.5
		wheel_pivot.add_child(rim)

	# 2. Pneumatic Lift + Suspension Group
	_suspension_group = Node3D.new()
	_suspension_group.name = "SuspensionGroup"
	add_child(_suspension_group)

	var outer_cyl := _make_cyl(0.034, 0.24, mat_dark, Vector3(0.0, 0.25, 0.0))
	_suspension_group.add_child(outer_cyl)

	var inner_rod := _make_cyl(0.022, 0.16, mat_metal, Vector3(0.0, 0.36, 0.0))
	_suspension_group.add_child(inner_rod)

	# 3. Seat Swivel + Chair Body
	_seat_swivel = Node3D.new()
	_seat_swivel.name = "SeatSwivel"
	_seat_swivel.position = Vector3(0.0, 0.44, 0.0)
	_suspension_group.add_child(_seat_swivel)

	var mech := _make_box(Vector3(0.22, 0.055, 0.24), mat_dark, Vector3(0.0, -0.02, 0.02))
	_seat_swivel.add_child(mech)

	# Seat Cushion
	var seat_pad := _make_box(Vector3(seat_w, cushion_h, 0.48), mat_primary, Vector3(0.0, cushion_h * 0.5, 0.02))
	_seat_swivel.add_child(seat_pad)

	# Front waterfall lip
	var lip := _make_cyl(cushion_h * 0.5, seat_w, mat_primary, Vector3(0.0, cushion_h * 0.5, -0.22))
	lip.rotation.z = PI * 0.5
	_seat_swivel.add_child(lip)

	# Racing side bolsters for Developer / Manager / CEO
	if tier >= 2:
		for s in [-1.0, 1.0]:
			var bolster := _make_box(Vector3(0.075, cushion_h * 1.35, 0.44), mat_accent, Vector3(s * (seat_w * 0.5 + 0.02), cushion_h * 0.68, 0.03))
			bolster.rotation.z = -s * 0.22
			_seat_swivel.add_child(bolster)

	# Spine + Backrest
	var spine := _make_box(Vector3(0.09, back_h * 0.72, 0.055), mat_metal, Vector3(0.0, back_h * 0.30, 0.27))
	spine.rotation.x = -0.14
	_seat_swivel.add_child(spine)

	var back_panel := _make_box(Vector3(seat_w * 0.92, back_h, 0.075), mat_primary, Vector3(0.0, cushion_h + back_h * 0.52, 0.24))
	back_panel.rotation.x = -0.14
	_seat_swivel.add_child(back_panel)

	# Accent racing stripe down backrest
	var stripe := _make_box(Vector3(0.11, back_h * 0.88, 0.082), mat_accent, Vector3(0.0, cushion_h + back_h * 0.52, 0.242))
	stripe.rotation.x = -0.14
	_seat_swivel.add_child(stripe)

	if tier >= 2:
		# Winged shoulder bolsters & headrest
		for s in [-1.0, 1.0]:
			var wing := _make_box(Vector3(0.08, back_h * 0.65, 0.085), mat_accent, Vector3(s * (seat_w * 0.46), cushion_h + back_h * 0.55, 0.21))
			wing.rotation.x = -0.14
			wing.rotation.y = -s * 0.28
			_seat_swivel.add_child(wing)
		var headrest := _make_box(Vector3(0.24, 0.16, 0.085), mat_primary, Vector3(0.0, cushion_h + back_h + 0.08, 0.29))
		headrest.rotation.x = -0.08
		_seat_swivel.add_child(headrest)

	if tier == 4:
		# CEO Gold Crown Emblem on headrest
		var crown := _make_box(Vector3(0.14, 0.05, 0.095), mat_metal, Vector3(0.0, cushion_h + back_h + 0.15, 0.295))
		_seat_swivel.add_child(crown)

	# Armrests
	var arm_x := seat_w * 0.5 + 0.05
	for s in [-1.0, 1.0]:
		var post := _make_box(Vector3(0.036, 0.21, 0.042), mat_metal, Vector3(s * arm_x, 0.11, 0.04))
		_seat_swivel.add_child(post)
		var pad_len := 0.26 if arm_style == "basic" else 0.34
		var pad_mat := mat_dark if arm_style == "basic" else mat_primary
		var arm_pad := _make_box(Vector3(0.065, 0.038, pad_len), pad_mat, Vector3(s * arm_x, 0.22, -0.01))
		_seat_swivel.add_child(arm_pad)

	# Twin Boost Canisters + Flame Nozzles
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(0.25, 0.85, 1.0)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(0.18, 0.80, 1.0)
	flame_mat.emission_energy_multiplier = 4.5
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for s in [-1.0, 1.0]:
		var can := _make_cyl(0.042, 0.26, mat_accent, Vector3(s * 0.13, cushion_h + 0.22, 0.33))
		can.rotation.x = 0.24
		_seat_swivel.add_child(can)

		var nozzle := _make_cyl(0.028, 0.06, mat_dark, Vector3(s * 0.13, cushion_h + 0.11, 0.37))
		nozzle.rotation.x = PI * 0.5 - 0.15
		_seat_swivel.add_child(nozzle)

		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.030
		cone.bottom_radius = 0.003
		cone.height = 0.36
		cone.radial_segments = 8
		flame.mesh = cone
		flame.material_override = flame_mat
		flame.position = Vector3(s * 0.13, cushion_h + 0.08, 0.54)
		flame.rotation.x = PI * 0.5 - 0.10
		flame.visible = false
		_seat_swivel.add_child(flame)
		_boost_flames.append(flame)

	if enable_boost_light:
		_boost_light = OmniLight3D.new()
		_boost_light.light_color = Color(0.25, 0.82, 1.0)
		_boost_light.light_energy = 0.0
		_boost_light.omni_range = 3.2
		_boost_light.position = Vector3(0.0, cushion_h + 0.12, 0.55)
		_seat_swivel.add_child(_boost_light)

	# 4. Seated Employee Driver Character
	_build_employee_driver(cushion_h, seat_w, tier)
	_built = true


func _build_employee_driver(cushion_h: float, seat_w: float, tier: int) -> void:
	var mat_shirt := ProceduralMaterials.make_colored_material(shirt_color, 0.72, 0.02)
	var mat_tie := ProceduralMaterials.make_colored_material(tie_color, 0.45, 0.08)
	var mat_pants := ProceduralMaterials.make_colored_material(Color(0.11, 0.13, 0.17), 0.75, 0.04)
	var mat_skin := ProceduralMaterials.make_colored_material(Color(0.84, 0.66, 0.54), 0.62, 0.02)
	var mat_hair := ProceduralMaterials.make_colored_material(Color(0.14, 0.10, 0.08), 0.58, 0.05)
	var mat_shoe := ProceduralMaterials.make_colored_material(Color(0.07, 0.07, 0.08), 0.28, 0.25)
	var mat_shades := ProceduralMaterials.make_colored_material(Color(0.05, 0.06, 0.09), 0.10, 0.85)

	var char_root := Node3D.new()
	char_root.name = "EmployeeDriver"
	char_root.position = Vector3(0.0, cushion_h + 0.03, 0.02)
	_seat_swivel.add_child(char_root)

	# Pelvis seated on cushion
	var pelvis := _make_box(Vector3(0.26, 0.11, 0.22), mat_pants, Vector3(0.0, 0.055, 0.02))
	char_root.add_child(pelvis)

	# Legs (Left & Right)
	for idx in 2:
		var s := -1.0 if idx == 0 else 1.0
		var leg_pivot := Node3D.new()
		leg_pivot.position = Vector3(s * 0.10, 0.06, -0.06)
		char_root.add_child(leg_pivot)
		if idx == 0:
			_left_leg = leg_pivot
		else:
			_right_leg = leg_pivot

		var thigh := _make_cyl(0.058, 0.34, mat_pants, Vector3(0.0, -0.02, -0.15))
		thigh.rotation.x = PI * 0.46
		leg_pivot.add_child(thigh)

		var shin := _make_cyl(0.048, 0.34, mat_pants, Vector3(s * 0.015, -0.20, -0.31))
		shin.rotation.x = 0.18
		leg_pivot.add_child(shin)

		var shoe := _make_box(Vector3(0.09, 0.06, 0.18), mat_shoe, Vector3(s * 0.015, -0.36, -0.37))
		leg_pivot.add_child(shoe)

	# Torso Pivot
	_torso_pivot = Node3D.new()
	_torso_pivot.position = Vector3(0.0, 0.11, 0.04)
	char_root.add_child(_torso_pivot)

	var torso := _make_box(Vector3(0.30, 0.40, 0.19), mat_shirt, Vector3(0.0, 0.21, 0.0))
	_torso_pivot.add_child(torso)

	# Suit jacket sides for Manager & CEO
	if tier >= 3:
		var jacket_mat := ProceduralMaterials.make_colored_material(Color(0.09, 0.10, 0.13), 0.55, 0.08)
		for s in [-1.0, 1.0]:
			var lapel := _make_box(Vector3(0.11, 0.41, 0.205), jacket_mat, Vector3(s * 0.105, 0.21, 0.0))
			_torso_pivot.add_child(lapel)

	# Tie
	var tie := _make_box(Vector3(0.048, 0.27, 0.025), mat_tie, Vector3(0.0, 0.22, -0.10))
	_torso_pivot.add_child(tie)

	# Head Pivot
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 0.44, -0.01)
	_torso_pivot.add_child(_head_pivot)

	var neck := _make_cyl(0.045, 0.08, mat_skin, Vector3(0.0, 0.03, 0.0))
	_head_pivot.add_child(neck)

	var head := _make_sphere(0.115, mat_skin, Vector3(0.0, 0.14, -0.01))
	head.scale = Vector3(0.92, 1.08, 0.98)
	_head_pivot.add_child(head)

	var hair := _make_box(Vector3(0.21, 0.09, 0.22), mat_hair, Vector3(0.0, 0.22, 0.01))
	_head_pivot.add_child(hair)

	# Sleek racing/office shades for speed vibe
	var shades := _make_box(Vector3(0.18, 0.042, 0.05), mat_shades, Vector3(0.0, 0.15, -0.11))
	_head_pivot.add_child(shades)

	# Arms gripping the armrests / ready to steer
	var arm_x := seat_w * 0.5 + 0.02
	for idx in 2:
		var s := -1.0 if idx == 0 else 1.0
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(s * 0.18, 0.37, 0.0)
		_torso_pivot.add_child(arm_pivot)
		if idx == 0:
			_left_arm = arm_pivot
		else:
			_right_arm = arm_pivot

		var upper_arm := _make_cyl(0.042, 0.23, mat_shirt, Vector3(s * 0.04, -0.11, -0.03))
		upper_arm.rotation.z = s * 0.22
		upper_arm.rotation.x = 0.24
		arm_pivot.add_child(upper_arm)

		var forearm := _make_cyl(0.035, 0.22, mat_shirt, Vector3(s * (arm_x - 0.18), -0.22, -0.14))
		forearm.rotation.x = 1.28
		arm_pivot.add_child(forearm)

		var hand := _make_sphere(0.038, mat_skin, Vector3(s * (arm_x - 0.18), -0.23, -0.25))
		arm_pivot.add_child(hand)


func trigger_collision_flinch() -> void:
	_flinch_timer = 0.35


func set_victory_mode(enabled: bool) -> void:
	_victory_mode = enabled


func update_visuals(
	delta: float,
	forward_speed: float,
	max_speed: float,
	steer_input: float,
	lateral_speed: float,
	is_drifting: bool,
	is_boosting: bool,
	is_grounded: bool,
	suspension_offset: float
) -> void:
	if not _built:
		return

	_anim_time += delta
	if _flinch_timer > 0.0:
		_flinch_timer = maxf(0.0, _flinch_timer - delta)

	var speed_ratio := clampf(absf(forward_speed) / maxf(max_speed, 1.0), 0.0, 1.4)

	# 1. Spin caster wheels & swivel caster forks
	_wheel_spin_angle += forward_speed * delta * 18.0
	var target_fork_yaw := clampf(steer_input * 0.45 - lateral_speed * 0.05, -0.85, 0.85)
	for i in _caster_wheels.size():
		_caster_wheels[i].rotation.x = -_wheel_spin_angle
	for i in _caster_forks.size():
		_caster_forks[i].rotation.y = lerpf(_caster_forks[i].rotation.y, target_fork_yaw, minf(1.0, delta * 14.0))

	# 2. Suspension compression
	_suspension_group.position.y = lerpf(_suspension_group.position.y, suspension_offset, minf(1.0, delta * 16.0))

	# 3. Seat swivel & chair body tilt
	var drift_yaw := clampf(-steer_input * (0.28 if is_drifting else 0.12), -0.45, 0.45)
	var lean_roll := clampf(steer_input * (0.16 if is_drifting else 0.09) * minf(1.0, speed_ratio + 0.25), -0.24, 0.24)
	var accel_pitch := clampf(-forward_speed / maxf(max_speed, 1.0) * 0.08, -0.10, 0.06)
	if is_boosting:
		accel_pitch -= 0.06

	if _victory_mode:
		_seat_swivel.rotation.y = sin(_anim_time * 3.0) * 0.45
		_seat_swivel.rotation.z = lerpf(_seat_swivel.rotation.z, 0.0, delta * 8.0)
	else:
		_seat_swivel.rotation.y = lerpf(_seat_swivel.rotation.y, drift_yaw, minf(1.0, delta * 10.0))
		_seat_swivel.rotation.z = lerpf(_seat_swivel.rotation.z, lean_roll, minf(1.0, delta * 10.0))
		_seat_swivel.rotation.x = lerpf(_seat_swivel.rotation.x, accel_pitch, minf(1.0, delta * 10.0))

	# 4. Employee driver animation
	var flinch_pitch := sin(_flinch_timer * 28.0) * 0.24 * (_flinch_timer / 0.35) if _flinch_timer > 0.0 else 0.0
	var breath := sin(_anim_time * 3.2) * 0.018

	if _victory_mode:
		_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, -0.05, delta * 8.0)
		_torso_pivot.rotation.z = sin(_anim_time * 5.0) * 0.10
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 2.2 + sin(_anim_time * 8.0) * 0.35, delta * 10.0)
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 2.2 - sin(_anim_time * 8.0) * 0.35, delta * 10.0)
		_head_pivot.rotation.x = sin(_anim_time * 6.0) * 0.12
	else:
		var target_torso_pitch := (-0.22 if is_boosting else -0.12 * speed_ratio) + breath + flinch_pitch
		if forward_speed < -0.5:
			target_torso_pitch = 0.16 # Lean back on braking/reverse
		var target_torso_roll := lean_roll * 1.45
		_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, target_torso_pitch, minf(1.0, delta * 10.0))
		_torso_pivot.rotation.z = lerpf(_torso_pivot.rotation.z, target_torso_roll, minf(1.0, delta * 10.0))
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, steer_input * 0.26, minf(1.0, delta * 9.0))
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, -target_torso_pitch * 0.55, minf(1.0, delta * 9.0))

		var jump_arm := 1.15 if not is_grounded else 0.0
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, jump_arm + steer_input * 0.15, minf(1.0, delta * 10.0))
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, jump_arm - steer_input * 0.15, minf(1.0, delta * 10.0))
		var leg_kick := 0.22 if not is_grounded else 0.0
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, leg_kick, minf(1.0, delta * 10.0))
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, -leg_kick * 0.6, minf(1.0, delta * 10.0))

	# 5. Boost flames
	for flame in _boost_flames:
		flame.visible = is_boosting
		if is_boosting:
			var flicker := 0.85 + randf() * 0.45
			flame.scale = Vector3(1.0, flicker, 1.0)
	if _boost_light != null:
		_boost_light.light_energy = lerpf(_boost_light.light_energy, 2.2 if is_boosting else 0.0, minf(1.0, delta * 14.0))


func _make_box(size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	return mi


func _make_cyl(radius: float, height: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 12
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	return mi


func _make_sphere(radius: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = 12
	sph.rings = 8
	mi.mesh = sph
	mi.material_override = mat
	mi.position = pos
	return mi
