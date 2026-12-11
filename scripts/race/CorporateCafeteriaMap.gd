class_name CorporateCafeteriaMap
extends TrackCourse

## MAP 4: CORPORATE CAFETERIA (Atrium Bistro & Kitchen)
## Warm bistro tile floor, dining table slaloms, stainless-steel kitchen counters,
## espresso boost bar, vending machines, and amber/warm dining pendant lighting.


func _ready() -> void:
	track_id = "corporate_cafeteria"
	var pts: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.0, 0.0), "width": 12.0},       # Espresso Bar Straight
		{"pos": Vector3(0.0, 0.0, -44.0), "width": 11.5},     # Vending Alley
		{"pos": Vector3(26.0, 0.0, -72.0), "width": 11.0},    # Kitchen Entry
		{"pos": Vector3(68.0, 0.0, -68.0), "width": 10.5},    # Prep Island Chicane
		{"pos": Vector3(88.0, 0.0, -32.0), "width": 11.0},    # Serving Line Curve
		{"pos": Vector3(72.0, 0.0, 12.0), "width": 11.5},     # Bistro Patio
		{"pos": Vector3(86.0, 0.0, 56.0), "width": 11.0},     # Dining Hall Sweeper
		{"pos": Vector3(44.0, 0.0, 80.0), "width": 11.5},     # Dessert Island Bend
		{"pos": Vector3(0.0, 0.0, 58.0), "width": 11.5},      # Atrium Return
		{"pos": Vector3(-12.0, 0.0, 28.0), "width": 12.0},    # Final Cafeteria Sprint
	]
	build_track(
		pts,
		9,
		ProceduralMaterials.get_material("cafeteria_tile"),
		ProceduralMaterials.get_material("walnut_wood"),
		ProceduralMaterials.get_material("neon_amber"),
		10
	)


func _build_environment_details() -> void:
	_setup_lighting()
	_build_cafeteria_interior()
	_place_boost_and_powerups()


func _setup_lighting() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.04, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.38, 0.34)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.50
	env.fog_enabled = true
	env.fog_light_color = Color(0.14, 0.10, 0.08)
	env.fog_density = 0.0035
	world_env.environment = env
	_lights_root.add_child(world_env)

	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color(1.0, 0.88, 0.74)
	dir_light.light_energy = 1.25
	dir_light.shadow_enabled = true
	dir_light.directional_shadow_max_distance = 130.0
	dir_light.rotation_degrees = Vector3(-52.0, -24.0, 0.0)
	_lights_root.add_child(dir_light)

	for p in [
		Vector3(0.0, 6.5, -20.0),
		Vector3(48.0, 6.5, -52.0),
		Vector3(74.0, 6.5, 24.0),
		Vector3(24.0, 6.5, 58.0),
	]:
		var omni := OmniLight3D.new()
		omni.position = p
		omni.light_color = Color(1.0, 0.78, 0.48)
		omni.light_energy = 3.2
		omni.omni_range = 35.0
		_lights_root.add_child(omni)

	var probe := ReflectionProbe.new()
	probe.position = Vector3(40.0, 5.0, 0.0)
	probe.size = Vector3(170.0, 20.0, 195.0)
	probes_root.add_child(probe)


func _build_cafeteria_interior() -> void:
	var tile := ProceduralMaterials.get_material("cafeteria_tile")
	var wood := ProceduralMaterials.get_material("walnut_wood")
	var steel := ProceduralMaterials.get_material("brushed_metal")
	var glass := ProceduralMaterials.get_material("glass_partition")

	_props_root.add_child(_box(Vector3(170.0, 0.4, 200.0), tile, Vector3(40.0, -0.25, 0.0)))

	# Dining tables with bistro chairs
	var table_spots := [
		Vector3(32.0, 0.0, -34.0), Vector3(42.0, 0.0, -34.0),
		Vector3(32.0, 0.0, -22.0), Vector3(42.0, 0.0, -22.0),
		Vector3(34.0, 0.0, 28.0), Vector3(44.0, 0.0, 28.0),
		Vector3(34.0, 0.0, 40.0), Vector3(44.0, 0.0, 40.0),
		Vector3(-18.0, 0.0, -14.0), Vector3(-18.0, 0.0, -2.0),
	]
	for tp in table_spots:
		_add_dining_table(tp, wood, steel)

	# Stainless-steel food counters & kitchen prep stations
	_props_root.add_child(_box(Vector3(18.0, 1.15, 2.4), steel, Vector3(52.0, 0.58, -50.0)))
	_props_root.add_child(_box(Vector3(16.0, 0.95, 2.0), glass, Vector3(52.0, 1.55, -50.0)))
	_props_root.add_child(_box(Vector3(2.4, 1.15, 16.0), steel, Vector3(106.0, 0.58, -16.0)))

	# Vending Machines along Vending Alley
	for i in 4:
		var z := -16.0 - float(i) * 5.2
		_add_vending_machine(Vector3(-12.5, 0.0, z))


func _add_dining_table(pos: Vector3, wood: Material, metal: Material) -> void:
	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)
	root.add_child(_box(Vector3(2.4, 0.12, 2.4), wood, Vector3(0.0, 0.85, 0.0)))
	root.add_child(_box(Vector3(0.32, 0.82, 0.32), metal, Vector3(0.0, 0.41, 0.0)))
	for s in [-1.5, 1.5]:
		root.add_child(_box(Vector3(0.65, 0.52, 0.65), metal, Vector3(s, 0.26, 0.0)))


func _add_vending_machine(pos: Vector3) -> void:
	var body_mat := ProceduralMaterials.make_colored_material(Color(0.75, 0.16, 0.18), 0.32, 0.25)
	var glow_mat := ProceduralMaterials.get_material("neon_cyan")
	var root := Node3D.new()
	root.position = pos
	_props_root.add_child(root)
	root.add_child(_box(Vector3(1.4, 2.6, 1.3), body_mat, Vector3(0.0, 1.3, 0.0)))
	root.add_child(_box(Vector3(0.12, 1.8, 0.95), glow_mat, Vector3(0.68, 1.45, 0.0)))


func _place_boost_and_powerups() -> void:
	for b in [
		{"pos": Vector3(0.0, 0.03, -22.0), "yaw": 0.0},
		{"pos": Vector3(79.0, 0.03, 34.0), "yaw": PI},
	]:
		var pad := BoostPad.new()
		pad.position = b["pos"]
		pad.rotation.y = b["yaw"]
		_props_root.add_child(pad)

	for p in [
		Vector3(46.0, 0.0, -70.0),
		Vector3(82.0, 0.0, -14.0),
		Vector3(64.0, 0.0, 72.0),
		Vector3(-6.0, 0.0, 42.0),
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
