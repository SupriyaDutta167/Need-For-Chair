class_name CorporateOfficeMap
extends TrackCourse

## MAP 1: CORPORATE OFFICE
## Enclosed multi-room high-rise corporate headquarters at twilight:
## Grand Lobby, Cubicle Bullpen, Copy & Mail Room, Skyway Break Lounge, and Executive Boardroom,
## separated by drywall/glass partitions and 5 swinging double-door OfficeDoor portals.

const CEILING_Y := 6.2
const OFFICE_MIN_X := -32.0
const OFFICE_MAX_X := 128.0
const OFFICE_MIN_Z := -100.0
const OFFICE_MAX_Z := 104.0


func _ready() -> void:
	track_id = "corporate_office"
	var pts: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.0, 0.0), "width": 12.5},       # Start/Finish Lobby Straight
		{"pos": Vector3(0.0, 0.0, -48.0), "width": 12.0},     # Elevator Bank Straight
		{"pos": Vector3(18.0, 0.0, -78.0), "width": 11.5},    # Reception Sweeper
		{"pos": Vector3(56.0, 0.0, -82.0), "width": 11.0},    # Cubicle Zone Entry
		{"pos": Vector3(84.0, 0.0, -56.0), "width": 10.5},    # Cubicle Chicane 1
		{"pos": Vector3(70.0, 0.0, -24.0), "width": 10.5},    # Cubicle Chicane 2
		{"pos": Vector3(96.0, 0.0, 10.0), "width": 11.5},     # Printer Bay Straight
		{"pos": Vector3(98.0, 0.0, 54.0), "width": 12.0},     # Copy-Room Ramp Straight
		{"pos": Vector3(72.0, 0.0, 82.0), "width": 11.5},     # Glass Skyway Corner
		{"pos": Vector3(24.0, 0.0, 84.0), "width": 12.0},     # Conference Room Approach
		{"pos": Vector3(-12.0, 0.0, 62.0), "width": 11.5},    # Boardroom Hairpin
		{"pos": Vector3(-8.0, 0.0, 32.0), "width": 12.0},     # Executive Return Corridor
	]
	build_track(
		pts,
		9,
		ProceduralMaterials.get_material("terrazzo_floor"),
		ProceduralMaterials.get_material("cubicle_fabric"),
		ProceduralMaterials.get_material("hazard_stripe"),
		10
	)


func _build_environment_details() -> void:
	_setup_lighting_and_atmosphere()
	_build_outer_office_shell()
	_build_dropped_ceiling_and_troffers()
	_build_city_skyline()
	_build_room_dividers_and_doors()
	_build_grand_lobby()
	_build_cubicle_bullpen()
	_build_copy_and_mail_room()
	_build_skyway_break_lounge()
	_build_executive_boardroom()
	_place_boost_pads_and_powerups()
	_place_directional_chevrons()


func _setup_lighting_and_atmosphere() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psky := ProceduralSkyMaterial.new()
	psky.sky_top_color = Color(0.08, 0.13, 0.28)
	psky.sky_horizon_color = Color(0.44, 0.31, 0.38)
	psky.ground_bottom_color = Color(0.04, 0.05, 0.09)
	psky.ground_horizon_color = Color(0.18, 0.17, 0.24)
	psky.sun_angle_max = 28.0
	psky.sun_curve = 0.18
	sky.sky_material = psky
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.56, 0.64)
	env.ambient_light_energy = 0.82
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.52
	env.glow_bloom = 0.18
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.19, 0.27)
	env.fog_density = 0.0020
	world_env.environment = env
	_lights_root.add_child(world_env)

	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color(1.0, 0.93, 0.84)
	dir_light.light_energy = 1.05
	dir_light.shadow_enabled = true
	dir_light.directional_shadow_max_distance = 135.0
	dir_light.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	_lights_root.add_child(dir_light)

	# Balanced warm-white & clean daylight room lighting pools tucked below the 6.2m ceiling
	var room_lights := [
		{"pos": Vector3(-2.0, 5.2, -22.0), "color": Color(1.0, 0.94, 0.84), "energy": 3.0, "range": 42.0},   # Grand Lobby
		{"pos": Vector3(44.0, 5.2, -72.0), "color": Color(0.94, 0.97, 1.0), "energy": 3.0, "range": 44.0},   # Cubicle Bullpen
		{"pos": Vector3(88.0, 5.2, -62.0), "color": Color(0.94, 0.97, 1.0), "energy": 2.8, "range": 38.0},   # Cubicle East
		{"pos": Vector3(88.0, 5.2, -8.0), "color": Color(1.0, 0.95, 0.86), "energy": 3.1, "range": 42.0},    # Copy & Mail Room
		{"pos": Vector3(82.0, 5.2, 62.0), "color": Color(1.0, 0.91, 0.78), "energy": 3.1, "range": 42.0},    # Skyway Break Lounge
		{"pos": Vector3(18.0, 5.2, 72.0), "color": Color(1.0, 0.93, 0.82), "energy": 3.1, "range": 42.0},    # Executive Boardroom
	]
	for l in room_lights:
		var omni := OmniLight3D.new()
		omni.position = l["pos"]
		omni.light_color = l["color"]
		omni.light_energy = l["energy"]
		omni.omni_range = l["range"]
		omni.shadow_enabled = false
		_lights_root.add_child(omni)

	# Reflection probe for polished terrazzo floor & glass partitions
	var probe := ReflectionProbe.new()
	probe.position = Vector3(48.0, 3.4, 2.0)
	probe.size = Vector3(172.0, 14.0, 212.0)
	probe.intensity = 0.75
	probes_root.add_child(probe)


func _build_outer_office_shell() -> void:
	var floor_w := OFFICE_MAX_X - OFFICE_MIN_X
	var floor_d := OFFICE_MAX_Z - OFFICE_MIN_Z
	var center_x := (OFFICE_MIN_X + OFFICE_MAX_X) * 0.5
	var center_z := (OFFICE_MIN_Z + OFFICE_MAX_Z) * 0.5

	# Expansive sub-floor carpet deck beneath the entire office
	var deck := _prop_box(Vector3(floor_w + 4.0, 0.4, floor_d + 4.0), ProceduralMaterials.get_material("carpet_tile"), Vector3(center_x, -0.25, center_z))
	_props_root.add_child(deck)

	# Structural drywall/metal columns spanning floor to 6.2m ceiling (placed safely outside the track)
	var col_mat := ProceduralMaterials.get_material("drywall_office")
	var trim_mat := ProceduralMaterials.get_material("dark_metal")
	var accent_mat := ProceduralMaterials.get_material("neon_cyan")
	var col_positions := [
		Vector3(-22.0, 0.0, -24.0),
		Vector3(-22.0, 0.0, 12.0),
		Vector3(24.0, 0.0, -32.0),
		Vector3(26.0, 0.0, 12.0),
		Vector3(46.0, 0.0, -10.0),
		Vector3(118.0, 0.0, -36.0),
		Vector3(118.0, 0.0, 40.0),
		Vector3(64.0, 0.0, 44.0),
	]
	for cp in col_positions:
		_props_root.add_child(_prop_box(Vector3(2.1, CEILING_Y, 2.1), col_mat, Vector3(cp.x, CEILING_Y * 0.5, cp.z)))
		_props_root.add_child(_prop_box(Vector3(2.3, 0.40, 2.3), trim_mat, Vector3(cp.x, 0.20, cp.z)))
		_props_root.add_child(_prop_box(Vector3(2.3, 0.35, 2.3), trim_mat, Vector3(cp.x, CEILING_Y - 0.175, cp.z)))
		_props_root.add_child(_prop_box(Vector3(2.22, 0.18, 2.22), accent_mat, Vector3(cp.x, 2.8, cp.z)))

	# Perimeter glass curtain walls with sills, headers, and mullions overlooking the twilight skyline
	_build_curtain_wall(Vector3(OFFICE_MIN_X, 0.0, OFFICE_MIN_Z), Vector3(OFFICE_MAX_X, 0.0, OFFICE_MIN_Z), 0.70) # North
	_build_curtain_wall(Vector3(OFFICE_MIN_X, 0.0, OFFICE_MAX_Z), Vector3(OFFICE_MAX_X, 0.0, OFFICE_MAX_Z), 0.38) # South (Skyway panorama)
	_build_curtain_wall(Vector3(OFFICE_MAX_X, 0.0, OFFICE_MIN_Z), Vector3(OFFICE_MAX_X, 0.0, OFFICE_MAX_Z), 0.45) # East
	_build_curtain_wall(Vector3(OFFICE_MIN_X, 0.0, OFFICE_MIN_Z), Vector3(OFFICE_MIN_X, 0.0, OFFICE_MAX_Z), 0.70) # West


func _build_curtain_wall(a: Vector3, b: Vector3, sill_h: float) -> void:
	var diff := b - a
	diff.y = 0.0
	var length := diff.length()
	if length < 0.1:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length
	var yaw := atan2(dir.x, dir.z)

	var drywall := ProceduralMaterials.get_material("drywall_office")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var glass := ProceduralMaterials.get_material("glass_partition")

	var wall_root := Node3D.new()
	wall_root.position = mid
	wall_root.rotation.y = yaw
	_props_root.add_child(wall_root)

	# Lower sill, panoramic glass pane, and ceiling spandrel running along local Z
	wall_root.add_child(_prop_box(Vector3(0.45, sill_h, length), drywall, Vector3(0.0, sill_h * 0.5, 0.0)))
	var glass_h := CEILING_Y - sill_h - 0.30
	wall_root.add_child(_prop_box(Vector3(0.14, glass_h, length), glass, Vector3(0.0, sill_h + glass_h * 0.5, 0.0)))
	wall_root.add_child(_prop_box(Vector3(0.45, 0.30, length), dark, Vector3(0.0, CEILING_Y - 0.15, 0.0)))

	# Vertical window mullions every ~14m
	var bay_count := maxi(2, int(floor(length / 14.0)))
	for i in bay_count + 1:
		var z_off := -length * 0.5 + (float(i) / float(bay_count)) * length
		wall_root.add_child(_prop_box(Vector3(0.32, CEILING_Y, 0.24), dark, Vector3(0.0, CEILING_Y * 0.5, z_off)))


func _build_dropped_ceiling_and_troffers() -> void:
	var floor_w := OFFICE_MAX_X - OFFICE_MIN_X
	var floor_d := OFFICE_MAX_Z - OFFICE_MIN_Z
	var center_x := (OFFICE_MIN_X + OFFICE_MAX_X) * 0.5
	var center_z := (OFFICE_MIN_Z + OFFICE_MAX_Z) * 0.5

	# Acoustic grid ceiling at y = 6.2m (shadow casting disabled so directional light still models interior props)
	var ceiling := _prop_box(
		Vector3(floor_w + 1.0, 0.24, floor_d + 1.0),
		ProceduralMaterials.get_material("acoustic_ceiling"),
		Vector3(center_x, CEILING_Y + 0.12, center_z)
	)
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_props_root.add_child(ceiling)

	# Recessed glowing LED troffer grid
	var troffer_mat := ProceduralMaterials.get_material("ceiling_troffer")
	var bezel_mat := ProceduralMaterials.get_material("dark_metal")
	for x in range(-20, 120, 20):
		for z in range(-88, 96, 20):
			var panel := _prop_box(Vector3(2.8, 0.05, 1.35), troffer_mat, Vector3(float(x), CEILING_Y - 0.02, float(z)))
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_props_root.add_child(panel)

			var bezel := _prop_box(Vector3(3.05, 0.03, 1.60), bezel_mat, Vector3(float(x), CEILING_Y - 0.005, float(z)))
			bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_props_root.add_child(bezel)


func _build_city_skyline() -> void:
	var bld_mat := ProceduralMaterials.get_material("skyline_building")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2005
	for i in 30:
		var angle := (TAU / 30.0) * float(i)
		var radius := rng.randf_range(140.0, 195.0)
		var center := Vector3(48.0 + cos(angle) * radius, 0.0, sin(angle) * radius)
		var w := rng.randf_range(14.0, 28.0)
		var h := rng.randf_range(65.0, 145.0)
		var tower := _prop_box(Vector3(w, h, w), bld_mat, Vector3(center.x, h * 0.24 - 28.0, center.z))
		_props_root.add_child(tower)


func _build_room_dividers_and_doors() -> void:
	# 5 swinging OfficeDoor portals at the exact room transition waypoints
	var door_specs := [
		{"wp": 12, "label": "CUBICLE BULLPEN", "in_len": 32.0},
		{"wp": 38, "label": "COPY & MAIL ROOM", "in_len": 24.0},
		{"wp": 58, "label": "SKYWAY BREAK LOUNGE", "in_len": 43.0},
		{"wp": 76, "label": "EXECUTIVE BOARDROOM", "in_len": 45.0},
		{"wp": 96, "label": "GRAND LOBBY", "in_len": 38.0},
	]

	var n := waypoints.size()
	var inner_hubs: Array[Vector3] = []

	for spec in door_specs:
		var idx: int = int(spec["wp"]) % n
		var pos := waypoints[idx]
		var fwd := get_waypoint_direction(idx)
		var right := fwd.cross(Vector3.UP).normalized()
		var w := track_widths[idx]

		var door := OfficeDoor.new()
		door.door_width = w
		door.door_height = 4.0
		door.room_label = str(spec["label"])
		door.look_at_from_position(pos, pos + fwd, Vector3.UP)
		_props_root.add_child(door)

		# Flanking divider wall extending outward to the outer curtain wall
		var wall_offset := w * 0.5 + 0.65
		var out_start := pos - right * wall_offset
		var t_out := _ray_to_perimeter(out_start, -right)
		if t_out > 0.4:
			_add_divider_wall(out_start, out_start - right * t_out)

		# Flanking divider wall extending inward toward the central office core
		var in_start := pos + right * wall_offset
		var in_end := in_start + right * float(spec["in_len"])
		_add_divider_wall(in_start, in_end)
		inner_hubs.append(in_end)

	# Connect the 5 inward divider endpoints into an enclosed central office core
	for i in inner_hubs.size():
		var a := inner_hubs[i]
		var b := inner_hubs[(i + 1) % inner_hubs.size()]
		if a.distance_to(b) > 0.6:
			_add_divider_wall(a, b)


func _ray_to_perimeter(origin: Vector3, dir: Vector3) -> float:
	var t := 1e9
	if dir.x > 0.001:
		t = minf(t, (OFFICE_MAX_X - origin.x) / dir.x)
	elif dir.x < -0.001:
		t = minf(t, (OFFICE_MIN_X - origin.x) / dir.x)
	if dir.z > 0.001:
		t = minf(t, (OFFICE_MAX_Z - origin.z) / dir.z)
	elif dir.z < -0.001:
		t = minf(t, (OFFICE_MIN_Z - origin.z) / dir.z)
	return maxf(0.0, t)


func _add_divider_wall(a: Vector3, b: Vector3) -> void:
	var diff := b - a
	diff.y = 0.0
	var length := diff.length()
	if length < 0.25:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length
	var yaw := atan2(dir.x, dir.z)

	var drywall := ProceduralMaterials.get_material("drywall_office")
	var glass := ProceduralMaterials.get_material("glass_partition")
	var dark := ProceduralMaterials.get_material("dark_metal")

	var root := Node3D.new()
	root.position = mid
	root.rotation.y = yaw
	_props_root.add_child(root)

	# Lower drywall wainscoting (0..1.4m), glass clerestory (1.4..4.0m), upper transom drywall (4.0..6.2m)
	root.add_child(_prop_box(Vector3(0.38, 1.40, length), drywall, Vector3(0.0, 0.70, 0.0)))
	root.add_child(_prop_box(Vector3(0.10, 2.60, length), glass, Vector3(0.0, 2.70, 0.0)))
	root.add_child(_prop_box(Vector3(0.38, CEILING_Y - 4.0, length), drywall, Vector3(0.0, 4.0 + (CEILING_Y - 4.0) * 0.5, 0.0)))
	root.add_child(_prop_box(Vector3(0.42, 0.14, length), dark, Vector3(0.0, 1.42, 0.0)))
	root.add_child(_prop_box(Vector3(0.42, 0.14, length), dark, Vector3(0.0, 4.00, 0.0)))

	# Vertical aluminum mullions every ~6m
	var bays := maxi(1, int(floor(length / 6.0)))
	for i in range(1, bays):
		var z_off := -length * 0.5 + (float(i) / float(bays)) * length
		root.add_child(_prop_box(Vector3(0.24, 2.60, 0.16), dark, Vector3(0.0, 2.70, z_off)))


func _build_grand_lobby() -> void:
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var amber := ProceduralMaterials.get_material("neon_amber")
	var green := ProceduralMaterials.get_material("neon_green")
	var wood := ProceduralMaterials.get_material("walnut_wood")
	var marble := ProceduralMaterials.get_material("executive_marble")
	var glass := ProceduralMaterials.get_material("glass_partition")

	# Elevator bank along the west wall of the lobby straight
	for i in 4:
		var z_pos := -12.0 - float(i) * 9.0
		_props_root.add_child(_prop_box(Vector3(1.2, 4.2, 4.6), dark, Vector3(-13.0, 2.1, z_pos)))
		_props_root.add_child(_prop_box(Vector3(1.3, 3.4, 3.2), metal, Vector3(-12.85, 1.7, z_pos)))
		_props_root.add_child(_prop_box(Vector3(1.35, 0.25, 0.9), amber, Vector3(-12.85, 3.7, z_pos)))

	# Marble & walnut reception desk on the right side of the lobby
	var rec_pos := Vector3(14.0, 0.0, -24.0)
	var rec_root := Node3D.new()
	rec_root.position = rec_pos
	rec_root.rotation.y = -0.15
	_props_root.add_child(rec_root)
	rec_root.add_child(_prop_box(Vector3(2.2, 1.12, 8.2), wood, Vector3(0.0, 0.56, 0.0)))
	rec_root.add_child(_prop_box(Vector3(2.45, 0.14, 8.5), marble, Vector3(0.0, 1.16, 0.0)))
	rec_root.add_child(_prop_box(Vector3(2.3, 0.12, 8.3), amber, Vector3(0.0, 0.12, 0.0)))
	rec_root.add_child(_prop_box(Vector3(0.12, 0.45, 0.85), ProceduralMaterials.get_material("monitor_screen"), Vector3(-0.35, 1.44, -1.6)))
	rec_root.add_child(_prop_box(Vector3(0.12, 0.45, 0.85), ProceduralMaterials.get_material("monitor_screen"), Vector3(-0.35, 1.44, 1.6)))

	# Security turnstiles alongside the reception approach
	for i in 3:
		var tz := -6.0 - float(i) * 2.6
		var t_pos := Vector3(10.5, 0.0, tz)
		_props_root.add_child(_prop_box(Vector3(1.35, 1.02, 0.28), metal, t_pos + Vector3(0.0, 0.51, 0.0)))
		_props_root.add_child(_prop_box(Vector3(0.22, 0.10, 0.32), green, t_pos + Vector3(-0.45, 1.05, 0.0)))
		_props_root.add_child(_prop_box(Vector3(0.10, 0.88, 0.95), glass, t_pos + Vector3(0.0, 0.55, 0.62)))

	# Lobby lounge bench, water cooler, and potted plants
	_add_lounge_sofa(Vector3(13.5, 0.0, -8.0), -PI * 0.5)
	_add_water_cooler(Vector3(11.0, 0.0, -34.0))
	for p in [
		Vector3(-9.5, 0.0, -5.0),
		Vector3(9.5, 0.0, -5.0),
		Vector3(12.5, 0.0, -40.0),
		Vector3(-18.5, 0.0, 18.0),
	]:
		_add_potted_plant(p)


func _build_cubicle_bullpen() -> void:
	# Cubicle grid in the North Infield & spacious North-East Bullpen Wing
	var desk_coords := [
		Vector3(28.0, 0.0, -56.0),
		Vector3(36.0, 0.0, -64.0),
		Vector3(46.0, 0.0, -66.0),
		Vector3(44.0, 0.0, -56.0),
		Vector3(98.0, 0.0, -78.0),
		Vector3(108.0, 0.0, -78.0),
		Vector3(98.0, 0.0, -66.0),
		Vector3(108.0, 0.0, -66.0),
		Vector3(104.0, 0.0, -54.0),
		Vector3(114.0, 0.0, -54.0),
	]
	for pos in desk_coords:
		_add_cubicle_workstation(pos)

	_add_water_cooler(Vector3(22.0, 0.0, -60.0))
	_add_water_cooler(Vector3(92.0, 0.0, -56.0))
	_add_potted_plant(Vector3(24.0, 0.0, -66.0))
	_add_potted_plant(Vector3(92.0, 0.0, -72.0))

	# Wall-mounted whiteboards in the Cubicle Bullpen
	_add_whiteboard(Vector3(28.0, 2.2, -62.0), 0.35)
	_add_whiteboard(Vector3(126.5, 2.2, -64.0), -PI * 0.5)


func _build_copy_and_mail_room() -> void:
	# Copy-Room Launch Ramp & pre-ramp Boost Pad inside the Copy & Mail straight leading to Skyway doors
	if waypoints.size() > 57:
		var pad_pos := waypoints[55] + Vector3(0.0, 0.02, 0.0)
		var pad_fwd := get_waypoint_direction(55)
		var pad := BoostPad.new()
		pad.look_at_from_position(pad_pos, pad_pos + pad_fwd, Vector3.UP)
		_props_root.add_child(pad)

		var ramp_pos := waypoints[56]
		var ramp_fwd := get_waypoint_direction(56)
		var ramp_yaw := atan2(ramp_fwd.x, ramp_fwd.z)
		_add_ramp_wedge(ramp_pos, Vector3(5.6, 1.15, 7.5), ramp_yaw)

	# Giant Industrial Copy Machines / Printers
	for p in [
		Vector3(111.0, 0.0, -10.0),
		Vector3(111.0, 0.0, 4.0),
		Vector3(111.0, 0.0, 18.0),
		Vector3(79.0, 0.0, 14.0),
	]:
		_add_office_printer(p)

	# Stacked cardboard shipping boxes & metal supply racks
	for b in [
		Vector3(107.0, 0.0, -20.0),
		Vector3(115.0, 0.0, -18.0),
		Vector3(73.0, 0.0, 4.0),
		Vector3(77.0, 0.0, 22.0),
		Vector3(114.0, 0.0, 12.0),
	]:
		_add_cardboard_stack(b)

	for r in [
		Vector3(121.0, 0.0, -14.0),
		Vector3(121.0, 0.0, 0.0),
		Vector3(121.0, 0.0, 14.0),
		Vector3(64.0, 0.0, 10.0),
	]:
		_add_supply_rack(r)


func _build_skyway_break_lounge() -> void:
	# Espresso bar in the infield lounge pocket
	_add_espresso_bar(Vector3(70.0, 0.0, 50.0), 0.25)

	# Illuminated vending machines against the inner lounge core
	for i in 3:
		_add_vending_machine(Vector3(58.0, 0.0, 41.0 + float(i) * 4.4))

	# Deep-navy lounge sofas & break tables
	_add_lounge_sofa(Vector3(70.0, 0.0, 62.0), PI * 0.5)
	_add_lounge_sofa(Vector3(77.0, 0.0, 58.0), 0.0)
	_add_break_table(Vector3(73.0, 0.0, 60.0))
	_add_break_table(Vector3(114.0, 0.0, 72.0))
	_add_lounge_sofa(Vector3(114.0, 0.0, 67.5), 0.0)
	_add_potted_plant(Vector3(64.0, 0.0, 68.0))
	_add_potted_plant(Vector3(118.0, 0.0, 82.0))


func _build_executive_boardroom() -> void:
	var glass := ProceduralMaterials.get_material("glass_partition")
	var wood := ProceduralMaterials.get_material("walnut_wood")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var screen_mat := ProceduralMaterials.get_material("monitor_screen")
	var amber := ProceduralMaterials.get_material("neon_amber")
	var cyan := ProceduralMaterials.get_material("neon_cyan")

	# Glass-and-walnut Executive Boardroom suite inside the southern hairpin
	var center := Vector3(16.0, 0.0, 67.0)
	_props_root.add_child(_prop_box(Vector3(15.0, 3.8, 0.20), glass, center + Vector3(0.0, 1.9, -5.2)))
	_props_root.add_child(_prop_box(Vector3(15.0, 0.85, 0.28), wood, center + Vector3(0.0, 0.425, -5.2)))
	_props_root.add_child(_prop_box(Vector3(0.20, 3.8, 10.4), glass, center + Vector3(7.5, 1.9, 0.0)))
	_props_root.add_child(_prop_box(Vector3(0.28, 0.85, 10.4), wood, center + Vector3(7.5, 0.425, 0.0)))

	# Long walnut boardroom table & base
	_props_root.add_child(_prop_box(Vector3(9.4, 0.16, 3.2), wood, center + Vector3(0.0, 0.88, 0.0)))
	_props_root.add_child(_prop_box(Vector3(6.2, 0.80, 1.2), dark, center + Vector3(0.0, 0.40, 0.0)))

	# Glowing quarterly presentation screen with stylized chart bars
	_props_root.add_child(_prop_box(Vector3(5.6, 2.5, 0.24), dark, center + Vector3(0.0, 2.35, -4.95)))
	_props_root.add_child(_prop_box(Vector3(5.2, 2.2, 0.18), screen_mat, center + Vector3(0.0, 2.35, -4.85)))
	_props_root.add_child(_prop_box(Vector3(0.55, 0.75, 0.20), cyan, center + Vector3(-1.2, 1.85, -4.82)))
	_props_root.add_child(_prop_box(Vector3(0.55, 1.15, 0.20), cyan, center + Vector3(-0.3, 2.05, -4.82)))
	_props_root.add_child(_prop_box(Vector3(0.55, 1.55, 0.20), amber, center + Vector3(0.6, 2.25, -4.82)))

	# Executive potted plants & boardroom credenza
	_add_potted_plant(center + Vector3(-8.2, 0.0, -4.5))
	_add_potted_plant(center + Vector3(8.5, 0.0, 4.5))
	_props_root.add_child(_prop_box(Vector3(4.2, 1.0, 1.1), wood, Vector3(-24.0, 0.5, 80.0)))
	_add_potted_plant(Vector3(-24.0, 0.0, 75.0))


func _place_boost_pads_and_powerups() -> void:
	# Strategic boost pads on main straights (Copy-Room boost pad is placed in _build_copy_and_mail_room)
	var boost_spots := [
		{"pos": Vector3(0.0, 0.02, -26.0), "yaw": 0.0},
		{"pos": Vector3(44.0, 0.02, 85.0), "yaw": PI * 0.5},
	]
	for b in boost_spots:
		var pad := BoostPad.new()
		pad.position = b["pos"]
		pad.rotation.y = b["yaw"]
		_props_root.add_child(pad)

	# Power-up pickup rows
	var pu_spots := [
		Vector3(52.0, 0.0, -81.0),
		Vector3(56.0, 0.0, -80.0),
		Vector3(77.0, 0.0, -34.0),
		Vector3(97.0, 0.0, 12.0),
		Vector3(68.0, 0.0, 82.0),
		Vector3(-9.0, 0.0, 48.0),
	]
	for p in pu_spots:
		var pu := PowerUpPickup.new()
		pu.position = p
		_props_root.add_child(pu)


func _place_directional_chevrons() -> void:
	var corner_indices := [14, 24, 42, 66, 86, 94]
	var chevron_mat := ProceduralMaterials.get_material("neon_amber")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var n := waypoints.size()

	for idx in corner_indices:
		if idx >= n:
			continue
		var pos := waypoints[idx]
		var fwd := get_waypoint_direction(idx)
		var next_fwd := get_waypoint_direction(idx + 3)
		var turn_sign := signf(fwd.cross(next_fwd).y)
		var right := fwd.cross(Vector3.UP).normalized()
		var side := -turn_sign if absf(turn_sign) > 0.1 else 1.0
		var w := track_widths[idx] * 0.5 + 2.2

		var sign_pos := pos + right * (side * w) + Vector3(0.0, 1.8, 0.0)
		var board := _prop_box(Vector3(2.8, 1.1, 0.22), dark, sign_pos)
		board.look_at_from_position(sign_pos, sign_pos - fwd, Vector3.UP)
		_props_root.add_child(board)

		var glow := _prop_box(Vector3(2.4, 0.65, 0.26), chevron_mat, sign_pos)
		glow.look_at_from_position(sign_pos, sign_pos - fwd, Vector3.UP)
		_props_root.add_child(glow)


func _add_cubicle_workstation(pos: Vector3) -> void:
	var wall_mat := ProceduralMaterials.get_material("cubicle_fabric")
	var desk_mat := ProceduralMaterials.get_material("desk_top_light")
	var mon_mat := ProceduralMaterials.get_material("monitor_screen")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var lamp_mat := ProceduralMaterials.get_material("neon_amber")

	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)

	root.add_child(_prop_box(Vector3(3.6, 1.45, 0.16), wall_mat, Vector3(0.0, 0.725, -1.2)))
	root.add_child(_prop_box(Vector3(0.16, 1.45, 2.4), wall_mat, Vector3(-1.8, 0.725, 0.0)))
	root.add_child(_prop_box(Vector3(3.2, 0.09, 1.2), desk_mat, Vector3(0.0, 0.78, -0.55)))
	root.add_child(_prop_box(Vector3(0.85, 0.48, 0.08), mon_mat, Vector3(-0.45, 1.12, -0.82)))
	root.add_child(_prop_box(Vector3(0.85, 0.48, 0.08), mon_mat, Vector3(0.55, 1.12, -0.82)))
	root.add_child(_prop_box(Vector3(0.28, 0.48, 0.55), dark, Vector3(1.25, 1.05, -0.65)))
	# Desk lamp + filing cabinet
	root.add_child(_prop_box(Vector3(0.10, 0.36, 0.10), metal, Vector3(-1.25, 1.00, -0.80)))
	root.add_child(_prop_box(Vector3(0.24, 0.08, 0.16), lamp_mat, Vector3(-1.18, 1.20, -0.78)))
	root.add_child(_prop_box(Vector3(0.58, 1.05, 0.65), metal, Vector3(-1.45, 0.525, 0.55)))


func _add_whiteboard(pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	_props_root.add_child(root)

	var dark := ProceduralMaterials.get_material("dark_metal")
	var board := ProceduralMaterials.get_material("whiteboard")
	root.add_child(_prop_box(Vector3(3.6, 1.75, 0.12), dark, Vector3.ZERO))
	root.add_child(_prop_box(Vector3(3.36, 1.52, 0.15), board, Vector3.ZERO))
	# Marker chart accents
	root.add_child(_prop_box(Vector3(1.1, 0.08, 0.17), ProceduralMaterials.get_material("neon_cyan"), Vector3(-0.7, 0.28, 0.0)))
	root.add_child(_prop_box(Vector3(1.5, 0.08, 0.17), ProceduralMaterials.get_material("neon_amber"), Vector3(-0.5, -0.05, 0.0)))


func _add_office_printer(pos: Vector3) -> void:
	var body_mat := ProceduralMaterials.make_colored_material(Color(0.84, 0.86, 0.88), 0.38, 0.1)
	var dark := ProceduralMaterials.get_material("dark_metal")
	var cyan := ProceduralMaterials.get_material("neon_cyan")

	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)
	root.add_child(_prop_box(Vector3(1.7, 1.45, 1.35), body_mat, Vector3(0.0, 0.725, 0.0)))
	root.add_child(_prop_box(Vector3(1.45, 0.20, 1.15), dark, Vector3(0.0, 1.52, 0.0)))
	root.add_child(_prop_box(Vector3(0.48, 0.12, 0.18), cyan, Vector3(-0.42, 1.62, 0.38)))


func _add_cardboard_stack(pos: Vector3) -> void:
	var box_mat := ProceduralMaterials.get_material("cardboard_box")
	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)

	root.add_child(_prop_box(Vector3(1.4, 1.0, 1.4), box_mat, Vector3(-0.75, 0.5, 0.0)))
	root.add_child(_prop_box(Vector3(1.2, 0.9, 1.3), box_mat, Vector3(0.70, 0.45, 0.15)))
	var top := _prop_box(Vector3(1.1, 0.85, 1.1), box_mat, Vector3(-0.15, 1.42, 0.05))
	top.rotation.y = 0.28
	root.add_child(top)


func _add_supply_rack(pos: Vector3) -> void:
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var box_mat := ProceduralMaterials.get_material("cardboard_box")
	var paper_mat := ProceduralMaterials.get_material("whiteboard")
	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)

	for sx in [-1.1, 1.1]:
		for sz in [-0.55, 0.55]:
			root.add_child(_prop_box(Vector3(0.10, 2.6, 0.10), metal, Vector3(sx, 1.3, sz)))
	for y in [0.45, 1.45, 2.45]:
		root.add_child(_prop_box(Vector3(2.3, 0.08, 1.2), metal, Vector3(0.0, y, 0.0)))
	root.add_child(_prop_box(Vector3(0.85, 0.62, 0.85), box_mat, Vector3(-0.55, 0.80, 0.0)))
	root.add_child(_prop_box(Vector3(0.75, 0.55, 0.85), paper_mat, Vector3(0.52, 0.77, 0.0)))
	root.add_child(_prop_box(Vector3(0.80, 0.58, 0.85), box_mat, Vector3(0.20, 1.78, 0.0)))


func _add_espresso_bar(pos: Vector3, yaw: float) -> void:
	var wood := ProceduralMaterials.get_material("walnut_wood")
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var amber := ProceduralMaterials.get_material("neon_amber")
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	_props_root.add_child(root)

	root.add_child(_prop_box(Vector3(6.2, 1.12, 1.8), wood, Vector3(0.0, 0.56, 0.0)))
	root.add_child(_prop_box(Vector3(6.4, 0.12, 2.0), metal, Vector3(0.0, 1.16, 0.0)))
	root.add_child(_prop_box(Vector3(1.5, 0.75, 0.9), dark, Vector3(-1.4, 1.58, 0.0)))
	root.add_child(_prop_box(Vector3(1.3, 0.12, 0.95), amber, Vector3(-1.4, 1.85, 0.0)))


func _add_vending_machine(pos: Vector3) -> void:
	var body_mat := ProceduralMaterials.make_colored_material(Color(0.18, 0.22, 0.28), 0.32, 0.35)
	var glow_mat := ProceduralMaterials.get_material("neon_cyan")
	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)
	root.add_child(_prop_box(Vector3(1.4, 2.6, 1.3), body_mat, Vector3(0.0, 1.3, 0.0)))
	root.add_child(_prop_box(Vector3(0.12, 1.8, 0.95), glow_mat, Vector3(0.68, 1.45, 0.0)))


func _add_lounge_sofa(pos: Vector3, yaw: float) -> void:
	var sofa := ProceduralMaterials.get_material("sofa_fabric")
	var metal := ProceduralMaterials.get_material("dark_metal")
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	_props_root.add_child(root)

	root.add_child(_prop_box(Vector3(3.4, 0.48, 1.25), sofa, Vector3(0.0, 0.34, 0.0)))
	root.add_child(_prop_box(Vector3(3.4, 0.75, 0.30), sofa, Vector3(0.0, 0.75, -0.48)))
	root.add_child(_prop_box(Vector3(0.28, 0.62, 1.25), sofa, Vector3(-1.56, 0.50, 0.0)))
	root.add_child(_prop_box(Vector3(0.28, 0.62, 1.25), sofa, Vector3(1.56, 0.50, 0.0)))
	root.add_child(_prop_box(Vector3(3.1, 0.12, 1.0), metal, Vector3(0.0, 0.06, 0.0)))


func _add_break_table(pos: Vector3) -> void:
	var top := ProceduralMaterials.get_material("desk_top_light")
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)
	root.add_child(_prop_box(Vector3(2.2, 0.10, 1.4), top, Vector3(0.0, 0.62, 0.0)))
	root.add_child(_prop_box(Vector3(0.25, 0.60, 0.25), metal, Vector3(0.0, 0.30, 0.0)))


func _add_water_cooler(pos: Vector3) -> void:
	var white := ProceduralMaterials.make_colored_material(Color(0.90, 0.92, 0.94), 0.3, 0.1)
	var jug_mat := ProceduralMaterials.make_colored_material(Color(0.25, 0.72, 0.96, 0.65), 0.1, 0.05)
	jug_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)
	root.add_child(_prop_box(Vector3(0.55, 1.05, 0.55), white, Vector3(0.0, 0.525, 0.0)))
	var jug := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.22
	cyl.height = 0.62
	jug.mesh = cyl
	jug.material_override = jug_mat
	jug.position = Vector3(0.0, 1.36, 0.0)
	root.add_child(jug)


func _add_potted_plant(pos: Vector3) -> void:
	var pot_mat := ProceduralMaterials.get_material("walnut_wood")
	var leaf_mat := ProceduralMaterials.get_material("plant_leaf")
	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)
	root.add_child(_prop_box(Vector3(0.75, 0.75, 0.75), pot_mat, Vector3(0.0, 0.375, 0.0)))
	var bush := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.65
	sph.height = 1.25
	bush.mesh = sph
	bush.material_override = leaf_mat
	bush.position = Vector3(0.0, 1.25, 0.0)
	root.add_child(bush)


func _add_ramp_wedge(pos: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 << 0
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = yaw
	_props_root.add_child(body)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := size.x * 0.5
	var hh := size.y
	var hl := size.z * 0.5

	var fl := Vector3(-hw, 0.0, -hl)
	var fr := Vector3(hw, 0.0, -hl)
	var bl := Vector3(-hw, hh, hl)
	var br := Vector3(hw, hh, hl)
	var bbl := Vector3(-hw, 0.0, hl)
	var bbr := Vector3(hw, 0.0, hl)

	# Sloped top face (facing +Y / -Z)
	_add_quad(st, bl, br, fr, fl, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	# Back vertical face (facing +Z)
	_add_quad(st, bbl, bbr, br, bl, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	st.generate_normals()
	var ramp_mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.mesh = ramp_mesh
	mi.material_override = ProceduralMaterials.get_material("hazard_stripe")
	body.add_child(mi)

	var col := CollisionShape3D.new()
	col.shape = ramp_mesh.create_trimesh_shape()
	body.add_child(col)


func _prop_box(size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	return mi
