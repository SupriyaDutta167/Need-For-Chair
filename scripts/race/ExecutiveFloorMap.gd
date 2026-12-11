class_name ExecutiveFloorMap
extends TrackCourse

## MAP 5: EXECUTIVE FLOOR (42nd Floor — The C-Suite Championship Track)
## Polished Carrara marble floors, crimson red-carpet borders, gold-trimmed columns,
## luxury boardroom suites, panoramic night skyline, and the final showdown vs the CEO!


func _ready() -> void:
	track_id = "executive_floor"
	var pts: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.0, 0.0), "width": 13.0},       # Grand C-Suite Foyer
		{"pos": Vector3(0.0, 0.0, -56.0), "width": 12.5},     # Marble Gallery
		{"pos": Vector3(32.0, 0.0, -90.0), "width": 12.0},    # North Penthouse Sweeper
		{"pos": Vector3(82.0, 0.0, -80.0), "width": 11.5},    # Executive Lounge Bend
		{"pos": Vector3(106.0, 0.0, -34.0), "width": 12.0},   # East Boardroom Straight
		{"pos": Vector3(102.0, 0.0, 32.0), "width": 12.0},    # Trophy Hallway
		{"pos": Vector3(66.0, 0.0, 78.0), "width": 11.5},     # CEO Office Hairpin
		{"pos": Vector3(16.0, 0.0, 82.0), "width": 12.0},     # Gold Atrium Curve
		{"pos": Vector3(-18.0, 0.0, 48.0), "width": 12.5},    # Final Sprint
	]
	build_track(
		pts,
		10,
		ProceduralMaterials.get_material("executive_marble"),
		ProceduralMaterials.get_material("walnut_wood"),
		ProceduralMaterials.get_material("crimson_carpet"),
		12
	)


func _build_environment_details() -> void:
	_setup_lighting()
	_build_executive_architecture()
	_build_skyline()
	_place_boost_and_powerups()


func _setup_lighting() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.42, 0.34)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.08, 0.06)
	env.fog_density = 0.0035
	world_env.environment = env
	_lights_root.add_child(world_env)

	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color(1.0, 0.88, 0.65)
	dir_light.light_energy = 1.35
	dir_light.shadow_enabled = true
	dir_light.directional_shadow_max_distance = 145.0
	dir_light.rotation_degrees = Vector3(-45.0, -38.0, 0.0)
	_lights_root.add_child(dir_light)

	for p in [
		Vector3(0.0, 8.5, -24.0),
		Vector3(58.0, 8.5, -76.0),
		Vector3(102.0, 8.5, 0.0),
		Vector3(38.0, 8.5, 74.0),
	]:
		var omni := OmniLight3D.new()
		omni.position = p
		omni.light_color = Color(1.0, 0.80, 0.38)
		omni.light_energy = 3.5
		omni.omni_range = 40.0
		_lights_root.add_child(omni)

	var probe := ReflectionProbe.new()
	probe.position = Vector3(45.0, 6.0, 0.0)
	probe.size = Vector3(190.0, 24.0, 220.0)
	probe.intensity = 0.85
	probes_root.add_child(probe)


func _build_executive_architecture() -> void:
	var crimson := ProceduralMaterials.get_material("crimson_carpet")
	var gold := ProceduralMaterials.get_material("gold_metal")
	var walnut := ProceduralMaterials.get_material("walnut_wood")
	var glass := ProceduralMaterials.get_material("glass_partition")

	_props_root.add_child(_box(Vector3(190.0, 0.4, 225.0), crimson, Vector3(45.0, -0.25, 0.0)))

	# Gold-trimmed marble/walnut columns & chandelier halos
	for cp in [
		Vector3(-18.0, 5.0, -24.0), Vector3(22.0, 5.0, -40.0),
		Vector3(56.0, 5.0, -24.0), Vector3(56.0, 5.0, 24.0),
		Vector3(24.0, 5.0, 38.0), Vector3(124.0, 5.0, 0.0),
	]:
		_props_root.add_child(_box(Vector3(2.4, 10.0, 2.4), walnut, cp))
		_props_root.add_child(_box(Vector3(2.65, 0.45, 2.65), gold, Vector3(cp.x, 2.8, cp.z)))
		_props_root.add_child(_box(Vector3(2.65, 0.55, 2.65), gold, Vector3(cp.x, 0.28, cp.z)))

	# Grand CEO Boardroom Suite in infield
	var suite := Vector3(44.0, 0.0, 0.0)
	_props_root.add_child(_box(Vector3(26.0, 4.4, 18.0), glass, suite + Vector3(0.0, 2.2, 0.0)))
	_props_root.add_child(_box(Vector3(16.0, 0.22, 5.0), walnut, suite + Vector3(0.0, 0.95, 0.0)))
	_props_root.add_child(_box(Vector3(16.4, 0.12, 5.4), gold, suite + Vector3(0.0, 0.85, 0.0)))

	# Perimeter panoramic windows
	_props_root.add_child(_box(Vector3(190.0, 9.5, 0.25), glass, Vector3(45.0, 4.75, -110.0)))
	_props_root.add_child(_box(Vector3(190.0, 9.5, 0.25), glass, Vector3(45.0, 4.75, 110.0)))
	_props_root.add_child(_box(Vector3(0.25, 9.5, 220.0), glass, Vector3(140.0, 4.75, 0.0)))
	_props_root.add_child(_box(Vector3(0.25, 9.5, 220.0), glass, Vector3(-42.0, 4.75, 0.0)))


func _build_skyline() -> void:
	var bld_mat := ProceduralMaterials.get_material("skyline_building")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 30:
		var ang := (TAU / 30.0) * float(i)
		var rad := rng.randf_range(148.0, 195.0)
		var w := rng.randf_range(16.0, 28.0)
		var h := rng.randf_range(70.0, 150.0)
		_props_root.add_child(_box(Vector3(w, h, w), bld_mat, Vector3(45.0 + cos(ang) * rad, h * 0.2 - 35.0, sin(ang) * rad)))


func _place_boost_and_powerups() -> void:
	for b in [
		{"pos": Vector3(0.0, 0.03, -28.0), "yaw": 0.0},
		{"pos": Vector3(104.0, 0.03, 0.0), "yaw": PI},
		{"pos": Vector3(40.0, 0.03, 80.0), "yaw": PI * 0.5},
	]:
		var pad := BoostPad.new()
		pad.position = b["pos"]
		pad.rotation.y = b["yaw"]
		_props_root.add_child(pad)

	for p in [
		Vector3(54.0, 0.0, -86.0),
		Vector3(104.0, 0.0, -14.0),
		Vector3(84.0, 0.0, 56.0),
		Vector3(-4.0, 0.0, 62.0),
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
