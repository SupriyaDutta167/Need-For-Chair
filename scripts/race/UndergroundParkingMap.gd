class_name UndergroundParkingMap
extends TrackCourse

## MAP 2: UNDERGROUND PARKING (Logistics & Fleet B2)
## Multi-level concrete parking structure with climbing spiral ramp to Upper Deck B1 (y=+5.2m),
## concrete columns, painted bays, parked sedans, and sharp industrial corners.


func _ready() -> void:
	track_id = "underground_parking"
	var pts: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.0, 0.0), "width": 12.5},       # Lower B2 Main Lane
		{"pos": Vector3(0.0, 0.0, -50.0), "width": 12.0},     # Pillar Straight
		{"pos": Vector3(36.0, 0.0, -76.0), "width": 11.5},    # Hairpin East
		{"pos": Vector3(76.0, 1.8, -56.0), "width": 11.0},    # Ramp Up Entry
		{"pos": Vector3(92.0, 4.8, -14.0), "width": 10.5},    # Upper Deck B1 Southbound
		{"pos": Vector3(84.0, 5.2, 42.0), "width": 11.0},     # Upper Deck Sweeper
		{"pos": Vector3(44.0, 5.2, 74.0), "width": 11.0},     # Upper Deck North Hairpin
		{"pos": Vector3(14.0, 3.0, 56.0), "width": 10.5},     # Downward Spiral Ramp
		{"pos": Vector3(-16.0, 0.0, 34.0), "width": 11.5},    # Lower B2 Return
	]
	build_track(
		pts,
		10,
		ProceduralMaterials.get_material("concrete_garage"),
		ProceduralMaterials.get_material("hazard_stripe"),
		ProceduralMaterials.get_material("dark_metal"),
		10
	)


func _build_environment_details() -> void:
	_setup_lighting()
	_build_garage_structure()
	_build_parked_cars_and_bays()
	_place_boost_and_powerups()


func _setup_lighting() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.36, 0.44)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.09, 0.12)
	env.fog_density = 0.005
	world_env.environment = env
	_lights_root.add_child(world_env)

	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color(0.75, 0.88, 1.0)
	dir_light.light_energy = 0.85
	dir_light.shadow_enabled = true
	dir_light.directional_shadow_max_distance = 130.0
	dir_light.rotation_degrees = Vector3(-55.0, 20.0, 0.0)
	_lights_root.add_child(dir_light)

	for p in [
		Vector3(0.0, 5.2, -25.0),
		Vector3(60.0, 6.2, -62.0),
		Vector3(88.0, 9.8, 16.0),
		Vector3(24.0, 8.2, 62.0),
	]:
		var omni := OmniLight3D.new()
		omni.position = p
		omni.light_color = Color(0.45, 0.86, 1.0)
		omni.light_energy = 3.2
		omni.omni_range = 36.0
		_lights_root.add_child(omni)

	var probe := ReflectionProbe.new()
	probe.position = Vector3(40.0, 5.0, 0.0)
	probe.size = Vector3(170.0, 24.0, 200.0)
	probes_root.add_child(probe)


func _build_garage_structure() -> void:
	var conc := ProceduralMaterials.get_material("concrete_garage")
	var hazard := ProceduralMaterials.get_material("hazard_stripe")
	var cyan := ProceduralMaterials.get_material("neon_cyan")

	# Lower concrete floor slab
	_props_root.add_child(_box(Vector3(175.0, 0.5, 200.0), conc, Vector3(40.0, -0.30, 0.0)))
	# Concrete ceiling slab high overhead
	_props_root.add_child(_box(Vector3(175.0, 0.6, 200.0), conc, Vector3(40.0, 11.5, 0.0)))

	# Heavy structural concrete columns
	var cols := [
		Vector3(-18.0, 5.5, -20.0), Vector3(18.0, 5.5, -20.0),
		Vector3(18.0, 5.5, 18.0), Vector3(52.0, 5.5, -30.0),
		Vector3(52.0, 5.5, 18.0), Vector3(114.0, 5.5, -20.0),
		Vector3(114.0, 5.5, 26.0), Vector3(-18.0, 5.5, 18.0),
	]
	for cp in cols:
		_props_root.add_child(_box(Vector3(2.4, 11.2, 2.4), conc, cp))
		_props_root.add_child(_box(Vector3(2.55, 1.4, 2.55), hazard, Vector3(cp.x, 0.7, cp.z)))

	# Overhead fluorescent light tubes
	for z in range(-75, 85, 22):
		_props_root.add_child(_box(Vector3(110.0, 0.18, 0.35), cyan, Vector3(42.0, 10.9, float(z))))


func _build_parked_cars_and_bays() -> void:
	var car_colors := [
		Color(0.65, 0.14, 0.16),
		Color(0.14, 0.32, 0.68),
		Color(0.74, 0.76, 0.80),
		Color(0.14, 0.16, 0.20),
	]
	var spots := [
		Vector3(-14.0, 0.0, -42.0), Vector3(-14.0, 0.0, -34.0),
		Vector3(15.0, 0.0, -36.0), Vector3(15.0, 0.0, -28.0),
		Vector3(46.0, 0.0, -46.0), Vector3(62.0, 0.0, -10.0),
	]
	for i in spots.size():
		_add_parked_sedan(spots[i], car_colors[i % car_colors.size()], PI * 0.5)


func _add_parked_sedan(pos: Vector3, col: Color, yaw: float) -> void:
	var body_mat := ProceduralMaterials.make_colored_material(col, 0.24, 0.55)
	var glass_mat := ProceduralMaterials.get_material("dark_metal")
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	_props_root.add_child(root)
	root.add_child(_box(Vector3(1.9, 0.75, 4.4), body_mat, Vector3(0.0, 0.55, 0.0)))
	root.add_child(_box(Vector3(1.65, 0.55, 2.2), glass_mat, Vector3(0.0, 1.15, -0.15)))


func _place_boost_and_powerups() -> void:
	for b in [
		{"pos": Vector3(0.0, 0.03, -24.0), "yaw": 0.0},
		{"pos": Vector3(88.0, 5.05, 14.0), "yaw": PI},
	]:
		var pad := BoostPad.new()
		pad.position = b["pos"]
		pad.rotation.y = b["yaw"]
		_props_root.add_child(pad)

	for p in [
		Vector3(24.0, 0.0, -72.0),
		Vector3(88.0, 5.0, -2.0),
		Vector3(62.0, 5.2, 66.0),
		Vector3(-10.0, 0.0, 26.0),
	]:
		var pu := PowerUpPickup.new()
		pu.position = p
		_props_root.add_child(pu)


func _box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	return mi
