class_name OfficeRooftopMap
extends TrackCourse

## MAP 3: OFFICE ROOFTOP (Skylight Helipad Deck)
## Open-air high-altitude skyscraper deck overlooking the night city skyline,
## glass atrium pavilions, narrow elevated skybridge, helipad jump, and green/cyan beacons.


func _ready() -> void:
	track_id = "office_rooftop"
	var pts: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.0, 0.0), "width": 12.0},       # Helipad Launch Straight
		{"pos": Vector3(0.0, 0.0, -48.0), "width": 10.5},     # Narrow Skybridge Entry
		{"pos": Vector3(24.0, 2.2, -78.0), "width": 9.0},     # Elevated Skybridge Crest
		{"pos": Vector3(62.0, 0.0, -76.0), "width": 11.0},    # Glass Pavilion Landing
		{"pos": Vector3(90.0, 0.0, -40.0), "width": 11.5},    # East Helipad Approach
		{"pos": Vector3(88.0, 0.0, 18.0), "width": 12.5},     # Helipad Deck
		{"pos": Vector3(68.0, 0.0, 66.0), "width": 11.0},     # Solar Array Sweeper
		{"pos": Vector3(20.0, 0.0, 74.0), "width": 10.5},     # HVAC Chicane
		{"pos": Vector3(-12.0, 0.0, 44.0), "width": 11.5},    # Final Skyline Turn
	]
	build_track(
		pts,
		9,
		ProceduralMaterials.get_material("rooftop_concrete"),
		ProceduralMaterials.get_material("glass_partition"),
		ProceduralMaterials.get_material("neon_green"),
		10
	)


func _build_environment_details() -> void:
	_setup_sky_and_lights()
	_build_rooftop_deck_and_skyline()
	_build_helipad_and_pavilions()
	_place_boost_and_powerups()


func _setup_sky_and_lights() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psky := ProceduralSkyMaterial.new()
	psky.sky_top_color = Color(0.04, 0.07, 0.16)
	psky.sky_horizon_color = Color(0.14, 0.22, 0.36)
	psky.ground_bottom_color = Color(0.02, 0.03, 0.06)
	psky.ground_horizon_color = Color(0.08, 0.12, 0.20)
	sky.sky_material = psky
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.70
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.16, 0.28)
	env.fog_density = 0.0032
	world_env.environment = env
	_lights_root.add_child(world_env)

	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color(0.82, 0.90, 1.0)
	dir_light.light_energy = 1.3
	dir_light.shadow_enabled = true
	dir_light.directional_shadow_max_distance = 140.0
	dir_light.rotation_degrees = Vector3(-42.0, -50.0, 0.0)
	_lights_root.add_child(dir_light)

	var probe := ReflectionProbe.new()
	probe.position = Vector3(40.0, 6.0, 0.0)
	probe.size = Vector3(180.0, 26.0, 200.0)
	probes_root.add_child(probe)


func _build_rooftop_deck_and_skyline() -> void:
	var deck_mat := ProceduralMaterials.get_material("rooftop_concrete")
	_props_root.add_child(_box(Vector3(165.0, 1.0, 190.0), deck_mat, Vector3(40.0, -0.58, 0.0)))

	# Towering night skyline surrounding the skyscraper roof
	var bld_mat := ProceduralMaterials.get_material("skyline_building")
	var rng := RandomNumberGenerator.new()
	rng.seed = 8080
	for i in 34:
		var ang := (TAU / 34.0) * float(i)
		var rad := rng.randf_range(128.0, 185.0)
		var w := rng.randf_range(15.0, 30.0)
		var h := rng.randf_range(80.0, 175.0)
		var y_top := rng.randf_range(-12.0, 38.0)
		_props_root.add_child(_box(Vector3(w, h, w), bld_mat, Vector3(40.0 + cos(ang) * rad, y_top - h * 0.5, sin(ang) * rad)))


func _build_helipad_and_pavilions() -> void:
	var glass := ProceduralMaterials.get_material("glass_partition")
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var amber := ProceduralMaterials.get_material("neon_amber")
	var green := ProceduralMaterials.get_material("neon_green")

	# Glass Sky-Pavilion in the center infield
	var pav := Vector3(42.0, 0.0, -18.0)
	_props_root.add_child(_box(Vector3(18.0, 5.2, 14.0), glass, pav + Vector3(0.0, 2.6, 0.0)))
	_props_root.add_child(_box(Vector3(18.8, 0.4, 14.8), metal, pav + Vector3(0.0, 5.3, 0.0)))
	_props_root.add_child(_box(Vector3(19.0, 0.25, 15.0), green, pav + Vector3(0.0, 5.55, 0.0)))

	# Helipad Circle & "H" Markings
	var h_center := Vector3(54.0, 0.05, 22.0)
	var pad := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 12.0
	cyl.bottom_radius = 12.0
	cyl.height = 0.08
	pad.mesh = cyl
	pad.material_override = ProceduralMaterials.get_material("dark_metal")
	pad.position = h_center
	_props_root.add_child(pad)

	_props_root.add_child(_box(Vector3(1.1, 0.12, 7.5), amber, h_center + Vector3(-2.6, 0.05, 0.0)))
	_props_root.add_child(_box(Vector3(1.1, 0.12, 7.5), amber, h_center + Vector3(2.6, 0.05, 0.0)))
	_props_root.add_child(_box(Vector3(5.2, 0.12, 1.1), amber, h_center + Vector3(0.0, 0.05, 0.0)))

	# Rooftop HVAC Units
	for pos in [Vector3(24.0, 1.2, 42.0), Vector3(32.0, 1.2, 42.0), Vector3(110.0, 1.2, -10.0)]:
		_props_root.add_child(_box(Vector3(4.5, 2.4, 3.2), metal, pos))


func _place_boost_and_powerups() -> void:
	for b in [
		{"pos": Vector3(0.0, 0.03, -24.0), "yaw": 0.0},
		{"pos": Vector3(88.0, 0.03, -8.0), "yaw": PI},
	]:
		var pad := BoostPad.new()
		pad.position = b["pos"]
		pad.rotation.y = b["yaw"]
		_props_root.add_child(pad)

	for p in [
		Vector3(24.0, 2.2, -78.0),
		Vector3(89.0, 0.0, 12.0),
		Vector3(50.0, 0.0, 70.0),
		Vector3(-8.0, 0.0, 32.0),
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
