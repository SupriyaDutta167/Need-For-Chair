class_name CorporateOfficeMap
extends TrackCourse

## MAP 1: CORPORATE OFFICE
## Nocturnal AAA street-racing atmosphere inside a massive multinational skyscraper floor:
## Grand Lobby, Cubicle Grid, Copy-Room Jump Ramp, Glass Skyway, Conference Room Hairpin, and City Skyline.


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
	_build_city_skyline()
	_build_lobby_and_elevators()
	_build_cubicle_clusters()
	_build_conference_room()
	_build_copy_room_ramp_and_props()
	_place_boost_pads_and_powerups()
	_place_directional_chevrons()


func _setup_lighting_and_atmosphere() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.38, 0.50)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.22
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.10, 0.16)
	env.fog_density = 0.0045
	world_env.environment = env
	_lights_root.add_child(world_env)

	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color(1.0, 0.90, 0.76)
	dir_light.light_energy = 1.15
	dir_light.shadow_enabled = true
	dir_light.directional_shadow_max_distance = 135.0
	dir_light.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	_lights_root.add_child(dir_light)

	# Warm overhead fluorescent / amber accent pools around key track sectors
	var light_spots := [
		{"pos": Vector3(0.0, 7.5, -12.0), "color": Color(1.0, 0.78, 0.45), "energy": 3.2, "range": 32.0},
		{"pos": Vector3(58.0, 7.5, -62.0), "color": Color(0.55, 0.85, 1.0), "energy": 3.0, "range": 34.0},
		{"pos": Vector3(95.0, 7.5, 28.0), "color": Color(1.0, 0.72, 0.35), "energy": 3.4, "range": 34.0},
		{"pos": Vector3(24.0, 7.5, 72.0), "color": Color(0.65, 0.88, 1.0), "energy": 3.2, "range": 34.0},
	]
	for l in light_spots:
		var omni := OmniLight3D.new()
		omni.position = l["pos"]
		omni.light_color = l["color"]
		omni.light_energy = l["energy"]
		omni.omni_range = l["range"]
		omni.shadow_enabled = false
		_lights_root.add_child(omni)

	# Reflection probe for polished terrazzo floor & glass
	var probe := ReflectionProbe.new()
	probe.position = Vector3(45.0, 6.0, 0.0)
	probe.size = Vector3(170.0, 22.0, 210.0)
	probe.intensity = 0.75
	probes_root.add_child(probe)


func _build_outer_office_shell() -> void:
	# Expansive sub-floor carpet/terrazzo deck beneath the entire office
	var deck := MeshInstance3D.new()
	var dmesh := BoxMesh.new()
	dmesh.size = Vector3(180.0, 0.4, 220.0)
	deck.mesh = dmesh
	deck.material_override = ProceduralMaterials.get_material("carpet_tile")
	deck.position = Vector3(45.0, -0.25, 0.0)
	_props_root.add_child(deck)

	# Structural concrete columns around the office floor
	var col_mat := ProceduralMaterials.get_material("office_wall")
	var trim_mat := ProceduralMaterials.get_material("dark_metal")
	var col_positions := [
		Vector3(-22, 4.5, -24), Vector3(-22, 4.5, 24),
		Vector3(36, 4.5, -36), Vector3(36, 4.5, 24),
		Vector3(56, 4.5, -2), Vector3(118, 4.5, -36),
		Vector3(118, 4.5, 36), Vector3(48, 4.5, 52),
	]
	for cp in col_positions:
		var col := _prop_box(Vector3(2.2, 9.0, 2.2), col_mat, cp)
		_props_root.add_child(col)
		var band := _prop_box(Vector3(2.35, 0.35, 2.35), ProceduralMaterials.get_material("neon_amber"), Vector3(cp.x, 2.6, cp.z))
		_props_root.add_child(band)
		var base := _prop_box(Vector3(2.4, 0.45, 2.4), trim_mat, Vector3(cp.x, 0.22, cp.z))
		_props_root.add_child(base)

	# Ceiling light beams overhead (creates strong sense of indoor skyscraper speed!)
	var beam_mat := ProceduralMaterials.get_material("dark_metal")
	var lamp_mat := ProceduralMaterials.make_colored_material(Color(0.88, 0.94, 1.0), 0.2, 0.0)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(0.82, 0.90, 1.0)
	lamp_mat.emission_energy_multiplier = 1.6

	for z in range(-90, 100, 24):
		var beam := _prop_box(Vector3(155.0, 0.45, 0.9), beam_mat, Vector3(45.0, 8.8, float(z)))
		_props_root.add_child(beam)
		var strip := _prop_box(Vector3(145.0, 0.14, 0.35), lamp_mat, Vector3(45.0, 8.5, float(z)))
		_props_root.add_child(strip)

	# Perimeter glass curtain walls overlooking the night skyline
	var glass_mat := ProceduralMaterials.get_material("glass_partition")
	var north_glass := _prop_box(Vector3(175.0, 8.5, 0.25), glass_mat, Vector3(45.0, 4.25, -102.0))
	var south_glass := _prop_box(Vector3(175.0, 8.5, 0.25), glass_mat, Vector3(45.0, 4.25, 104.0))
	var east_glass := _prop_box(Vector3(0.25, 8.5, 206.0), glass_mat, Vector3(132.0, 4.25, 1.0))
	var west_glass := _prop_box(Vector3(0.25, 8.5, 206.0), glass_mat, Vector3(-35.0, 4.25, 1.0))
	_props_root.add_child(north_glass)
	_props_root.add_child(south_glass)
	_props_root.add_child(east_glass)
	_props_root.add_child(west_glass)


func _build_city_skyline() -> void:
	var bld_mat := ProceduralMaterials.get_material("skyline_building")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2005
	for i in 28:
		var angle := (TAU / 28.0) * float(i)
		var radius := rng.randf_range(135.0, 185.0)
		var center := Vector3(45.0 + cos(angle) * radius, 0.0, sin(angle) * radius)
		var w := rng.randf_range(14.0, 28.0)
		var h := rng.randf_range(55.0, 135.0)
		var tower := _prop_box(Vector3(w, h, w), bld_mat, Vector3(center.x, h * 0.2 - 30.0, center.z))
		_props_root.add_child(tower)


func _build_lobby_and_elevators() -> void:
	# Elevator bank along the left side of the first straight
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var amber := ProceduralMaterials.get_material("neon_amber")
	var wood := ProceduralMaterials.get_material("walnut_wood")

	for i in 4:
		var z_pos := -14.0 - float(i) * 9.0
		var frame := _prop_box(Vector3(1.2, 4.2, 4.6), dark, Vector3(-10.5, 2.1, z_pos))
		var doors := _prop_box(Vector3(1.3, 3.4, 3.2), metal, Vector3(-10.35, 1.7, z_pos))
		var indicator := _prop_box(Vector3(1.35, 0.25, 0.9), amber, Vector3(-10.35, 3.7, z_pos))
		_props_root.add_child(frame)
		_props_root.add_child(doors)
		_props_root.add_child(indicator)

	# Reception desk in the north-west island
	var rec_desk := _prop_box(Vector3(7.5, 1.15, 2.2), wood, Vector3(14.0, 0.58, -56.0))
	rec_desk.rotation.y = 0.35
	var rec_trim := _prop_box(Vector3(7.6, 0.14, 2.3), amber, Vector3(14.0, 1.12, -56.0))
	rec_trim.rotation.y = 0.35
	_props_root.add_child(rec_desk)
	_props_root.add_child(rec_trim)

	# Water coolers & potted plants
	_add_water_cooler(Vector3(10.0, 0.0, -32.0))
	_add_water_cooler(Vector3(82.0, 0.0, -4.0))
	_add_potted_plant(Vector3(-8.5, 0.0, -6.0))
	_add_potted_plant(Vector3(8.5, 0.0, -6.0))
	_add_potted_plant(Vector3(18.0, 0.0, -64.0))


func _build_cubicle_clusters() -> void:
	# Rich cubicle grid in the inner office infield & east wing
	var desk_coords := [
		Vector3(38.0, 0.0, -58.0),
		Vector3(46.0, 0.0, -58.0),
		Vector3(38.0, 0.0, -48.0),
		Vector3(46.0, 0.0, -48.0),
		Vector3(54.0, 0.0, -38.0),
		Vector3(62.0, 0.0, -44.0),
		Vector3(110.0, 0.0, -18.0),
		Vector3(110.0, 0.0, -8.0),
		Vector3(110.0, 0.0, 2.0),
		Vector3(32.0, 0.0, 12.0),
		Vector3(42.0, 0.0, 12.0),
		Vector3(32.0, 0.0, 22.0),
		Vector3(42.0, 0.0, 22.0),
	]
	for pos in desk_coords:
		_add_cubicle_workstation(pos)


func _build_conference_room() -> void:
	var glass := ProceduralMaterials.get_material("glass_partition")
	var wood := ProceduralMaterials.get_material("walnut_wood")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var screen_mat := ProceduralMaterials.get_material("monitor_screen")

	# Infield glass-walled conference room near the southern hairpin
	var center := Vector3(18.0, 0.0, 56.0)
	var wall_n := _prop_box(Vector3(16.0, 3.6, 0.2), glass, center + Vector3(0.0, 1.8, -6.0))
	var wall_e := _prop_box(Vector3(0.2, 3.6, 12.0), glass, center + Vector3(8.0, 1.8, 0.0))
	var board_table := _prop_box(Vector3(9.5, 0.14, 3.2), wood, center + Vector3(0.0, 0.85, 0.0))
	var table_base := _prop_box(Vector3(6.0, 0.80, 1.2), dark, center + Vector3(0.0, 0.40, 0.0))
	var proj_screen := _prop_box(Vector3(5.2, 2.4, 0.18), screen_mat, center + Vector3(0.0, 2.2, -5.7))
	_props_root.add_child(wall_n)
	_props_root.add_child(wall_e)
	_props_root.add_child(board_table)
	_props_root.add_child(table_base)
	_props_root.add_child(proj_screen)


func _build_copy_room_ramp_and_props() -> void:
	# Physical launch ramp on the east straight (around z = 32, x = 97)
	_add_ramp_wedge(Vector3(97.0, 0.0, 32.0), Vector3(5.6, 1.15, 7.5), 0.0)

	# Giant Industrial Copy Machines / Printers alongside Printer Bay
	_add_office_printer(Vector3(110.0, 0.0, 24.0))
	_add_office_printer(Vector3(110.0, 0.0, 38.0))
	_add_office_printer(Vector3(10.0, 0.0, 40.0))


func _place_boost_pads_and_powerups() -> void:
	# Strategic boost pads on main straights
	var boost_spots := [
		{"pos": Vector3(0.0, 0.02, -26.0), "yaw": 0.0},
		{"pos": Vector3(97.0, 0.02, 22.0), "yaw": PI}, # Feeds right into the Copy-Room Ramp!
		{"pos": Vector3(48.0, 0.02, 83.0), "yaw": PI * 0.5},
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
	# Glowing amber/cyan turn chevrons at sharp corners so players read the track at 160 km/h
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
		var w := track_widths[idx] * 0.5 + 1.0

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

	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)

	root.add_child(_prop_box(Vector3(3.6, 1.45, 0.16), wall_mat, Vector3(0.0, 0.725, -1.2)))
	root.add_child(_prop_box(Vector3(0.16, 1.45, 2.4), wall_mat, Vector3(-1.8, 0.725, 0.0)))
	root.add_child(_prop_box(Vector3(3.2, 0.09, 1.2), desk_mat, Vector3(0.0, 0.78, -0.55)))
	root.add_child(_prop_box(Vector3(0.85, 0.48, 0.08), mon_mat, Vector3(-0.45, 1.12, -0.82)))
	root.add_child(_prop_box(Vector3(0.85, 0.48, 0.08), mon_mat, Vector3(0.55, 1.12, -0.82)))
	root.add_child(_prop_box(Vector3(0.28, 0.48, 0.55), dark, Vector3(1.25, 1.05, -0.65)))


func _add_office_printer(pos: Vector3) -> void:
	var body_mat := ProceduralMaterials.make_colored_material(Color(0.84, 0.86, 0.88), 0.38, 0.1)
	var dark := ProceduralMaterials.get_material("dark_metal")
	var cyan := ProceduralMaterials.get_material("neon_cyan")

	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)
	root.add_child(_prop_box(Vector3(1.6, 1.4, 1.3), body_mat, Vector3(0.0, 0.7, 0.0)))
	root.add_child(_prop_box(Vector3(1.4, 0.18, 1.1), dark, Vector3(0.0, 1.46, 0.0)))
	root.add_child(_prop_box(Vector3(0.45, 0.12, 0.18), cyan, Vector3(-0.4, 1.56, 0.35)))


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
