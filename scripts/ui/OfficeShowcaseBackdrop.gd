class_name OfficeShowcaseBackdrop
extends RefCounted

## Builds an after-hours corporate executive office corner around a showcase turntable.
## Parameterizes hero furniture placement so MainMenu (right-framed) and GarageScreen (left-framed)
## both keep their interactive UI clear while framing the chair against a lit night skyline.

const FLOOR_Y: float = -0.16
const FLOOR_TOP_Y: float = -0.11
const BACK_Z: float = -4.6
const LEFT_X: float = -4.8
const RIGHT_X: float = 6.4
const WALL_HEIGHT: float = 4.4
const WIN_LEFT_X: float = -2.8
const WIN_RIGHT_X: float = 4.6
const WIN_BOT_Y: float = 0.75
const WIN_TOP_Y: float = 3.55


static func build(parent: Node, hero_side: String = "right") -> Node3D:
	var root := Node3D.new()
	root.name = "OfficeShowcaseBackdrop"
	parent.add_child(root)

	_build_floor(root, hero_side)
	_build_architecture(root)
	_build_panoramic_window_and_skyline(root)
	_build_office_furniture(root, hero_side)
	_build_ceiling_accents(root, hero_side)
	return root


static func _build_floor(root: Node3D, hero_side: String) -> void:
	var floor_mi := _make_box(
		Vector3(16.0, 0.1, 16.0),
		ProceduralMaterials.get_material("terrazzo_floor"),
		Vector3(0.0, FLOOR_Y, 0.0)
	)
	floor_mi.name = "ShowroomFloor"
	root.add_child(floor_mi)

	var rug_x: float = 2.6 if hero_side == "right" else -2.7
	var rug := _make_box(
		Vector3(4.8, 0.012, 3.4),
		ProceduralMaterials.get_material("carpet_tile"),
		Vector3(rug_x, FLOOR_TOP_Y + 0.006, -2.9)
	)
	rug.name = "ExecutiveCarpetMat"
	root.add_child(rug)


static func _build_architecture(root: Node3D) -> void:
	var drywall := ProceduralMaterials.get_material("drywall_office")
	var walnut := ProceduralMaterials.get_material("walnut_wood")
	var dark := ProceduralMaterials.get_material("dark_metal")

	var wall_center_y: float = FLOOR_TOP_Y + WALL_HEIGHT * 0.5
	var wall_depth: float = 8.4
	var side_center_z: float = BACK_Z + wall_depth * 0.5

	# Ceiling slab so the interior reads as a true enclosed corporate office
	var ceiling := _make_box(Vector3(12.2, 0.14, wall_depth + 0.4), drywall, Vector3(0.8, FLOOR_TOP_Y + WALL_HEIGHT + 0.04, side_center_z))
	ceiling.name = "OfficeCeiling"
	root.add_child(ceiling)

	# Left architectural wall (drywall + walnut wainscoting + vertical accent slats)
	root.add_child(_make_box(Vector3(0.22, WALL_HEIGHT, wall_depth), drywall, Vector3(LEFT_X, wall_center_y, side_center_z)))
	root.add_child(_make_box(Vector3(0.26, 0.14, wall_depth), dark, Vector3(LEFT_X + 0.02, FLOOR_TOP_Y + 0.07, side_center_z)))
	root.add_child(_make_box(Vector3(0.08, 0.88, wall_depth - 0.2), walnut, Vector3(LEFT_X + 0.12, FLOOR_TOP_Y + 0.52, side_center_z)))
	for i in 5:
		var slat_z: float = BACK_Z + 0.55 + float(i) * 1.45
		root.add_child(_make_box(Vector3(0.06, WALL_HEIGHT - 0.3, 0.28), walnut, Vector3(LEFT_X + 0.12, wall_center_y, slat_z)))

	# Right architectural return wall
	root.add_child(_make_box(Vector3(0.22, WALL_HEIGHT, wall_depth), drywall, Vector3(RIGHT_X, wall_center_y, side_center_z)))
	root.add_child(_make_box(Vector3(0.26, 0.14, wall_depth), dark, Vector3(RIGHT_X - 0.02, FLOOR_TOP_Y + 0.07, side_center_z)))
	root.add_child(_make_box(Vector3(0.08, 0.88, wall_depth - 0.2), walnut, Vector3(RIGHT_X - 0.12, FLOOR_TOP_Y + 0.52, side_center_z)))

	# Back wall left & right corner piers (drywall + walnut accent paneling)
	var left_pier_w: float = WIN_LEFT_X - LEFT_X
	var left_pier_x: float = (LEFT_X + WIN_LEFT_X) * 0.5
	root.add_child(_make_box(Vector3(left_pier_w, WALL_HEIGHT, 0.24), drywall, Vector3(left_pier_x, wall_center_y, BACK_Z)))
	root.add_child(_make_box(Vector3(left_pier_w, 0.14, 0.28), dark, Vector3(left_pier_x, FLOOR_TOP_Y + 0.07, BACK_Z + 0.02)))
	root.add_child(_make_box(Vector3(left_pier_w - 0.25, WALL_HEIGHT - 0.4, 0.06), walnut, Vector3(left_pier_x, wall_center_y, BACK_Z + 0.14)))

	var right_pier_w: float = RIGHT_X - WIN_RIGHT_X
	var right_pier_x: float = (WIN_RIGHT_X + RIGHT_X) * 0.5
	root.add_child(_make_box(Vector3(right_pier_w, WALL_HEIGHT, 0.24), drywall, Vector3(right_pier_x, wall_center_y, BACK_Z)))
	root.add_child(_make_box(Vector3(right_pier_w, 0.14, 0.28), dark, Vector3(right_pier_x, FLOOR_TOP_Y + 0.07, BACK_Z + 0.02)))
	root.add_child(_make_box(Vector3(right_pier_w - 0.25, WALL_HEIGHT - 0.4, 0.06), walnut, Vector3(right_pier_x, wall_center_y, BACK_Z + 0.14)))

	# Back window bay kneewall + walnut sill + upper header soffit
	var bay_w: float = WIN_RIGHT_X - WIN_LEFT_X
	var bay_cx: float = (WIN_LEFT_X + WIN_RIGHT_X) * 0.5
	var knee_h: float = WIN_BOT_Y - FLOOR_TOP_Y
	root.add_child(_make_box(Vector3(bay_w, knee_h, 0.24), drywall, Vector3(bay_cx, FLOOR_TOP_Y + knee_h * 0.5, BACK_Z)))
	root.add_child(_make_box(Vector3(bay_w, 0.14, 0.28), dark, Vector3(bay_cx, FLOOR_TOP_Y + 0.07, BACK_Z + 0.02)))
	root.add_child(_make_box(Vector3(bay_w + 0.1, 0.07, 0.34), walnut, Vector3(bay_cx, WIN_BOT_Y + 0.02, BACK_Z + 0.04)))

	var soffit_h: float = (FLOOR_TOP_Y + WALL_HEIGHT) - WIN_TOP_Y
	root.add_child(_make_box(Vector3(bay_w, soffit_h, 0.26), drywall, Vector3(bay_cx, WIN_TOP_Y + soffit_h * 0.5, BACK_Z)))
	root.add_child(_make_box(Vector3(bay_w + 0.1, 0.08, 0.30), dark, Vector3(bay_cx, WIN_TOP_Y - 0.02, BACK_Z + 0.02)))


static func _build_panoramic_window_and_skyline(root: Node3D) -> void:
	var glass := ProceduralMaterials.get_material("glass_partition")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var bld_mat := ProceduralMaterials.get_material("skyline_building").duplicate() as StandardMaterial3D
	bld_mat.uv1_scale = Vector3(2.0, 5.0, 1.0)
	bld_mat.emission_energy_multiplier = 0.75

	var bay_w: float = WIN_RIGHT_X - WIN_LEFT_X
	var bay_h: float = WIN_TOP_Y - WIN_BOT_Y
	var bay_cx: float = (WIN_LEFT_X + WIN_RIGHT_X) * 0.5
	var bay_cy: float = (WIN_BOT_Y + WIN_TOP_Y) * 0.5

	var window_pane := _make_box(Vector3(bay_w, bay_h, 0.06), glass, Vector3(bay_cx, bay_cy, BACK_Z))
	window_pane.name = "PanoramicGlassBay"
	root.add_child(window_pane)

	# Structural window mullions dividing the panoramic bay into 4 panes
	for i in 5:
		var mx: float = WIN_LEFT_X + (bay_w / 4.0) * float(i)
		root.add_child(_make_box(Vector3(0.08, bay_h, 0.14), dark, Vector3(mx, bay_cy, BACK_Z)))

	# Distant lit skyline towers outside the panoramic glass bay
	var towers: Array[Dictionary] = [
		{"pos": Vector3(-11.8, -6.5, -26.0), "size": Vector3(4.6, 22.0, 4.6)},
		{"pos": Vector3(-7.4, -5.0, -32.0), "size": Vector3(5.4, 25.0, 5.4)},
		{"pos": Vector3(-3.8, -7.2, -24.0), "size": Vector3(4.0, 20.0, 4.0)},
		{"pos": Vector3(-0.6, -5.5, -29.5), "size": Vector3(4.8, 24.0, 4.8)},
		{"pos": Vector3(3.8, -5.2, -27.5), "size": Vector3(5.0, 24.0, 5.0)},
		{"pos": Vector3(8.6, -6.8, -25.0), "size": Vector3(4.4, 21.0, 4.4)},
		{"pos": Vector3(13.6, -4.5, -33.0), "size": Vector3(5.6, 26.0, 5.6)},
	]
	for t in towers:
		var tower := _make_box(t["size"], bld_mat, t["pos"])
		root.add_child(tower)


static func _build_office_furniture(root: Node3D, hero_side: String) -> void:
	if hero_side == "right":
		_add_executive_desk(root, Vector3(2.80, FLOOR_TOP_Y, -3.25), -0.34)
		_add_bookshelf(root, Vector3(5.25, FLOOR_TOP_Y, -3.85), -0.38)
		_add_potted_plant(root, Vector3(4.15, FLOOR_TOP_Y, -3.70), 1.05)
	else:
		_add_executive_desk(root, Vector3(-2.75, FLOOR_TOP_Y, -3.25), 0.42)
		_add_bookshelf(root, Vector3(-4.35, FLOOR_TOP_Y, -0.75), PI * 0.5)
		_add_potted_plant(root, Vector3(-4.05, FLOOR_TOP_Y, -2.25), 1.05)


static func _add_executive_desk(root: Node3D, pos: Vector3, yaw: float) -> void:
	var walnut := ProceduralMaterials.get_material("walnut_wood")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var screen := ProceduralMaterials.get_material("monitor_screen")
	var amber := ProceduralMaterials.get_material("neon_amber")

	var desk := Node3D.new()
	desk.name = "OfficeDesk"
	desk.position = pos
	desk.rotation.y = yaw
	root.add_child(desk)

	# Desk top + side pedestals
	desk.add_child(_make_box(Vector3(1.95, 0.08, 0.92), walnut, Vector3(0.0, 0.76, 0.0)))
	desk.add_child(_make_box(Vector3(0.46, 0.72, 0.82), dark, Vector3(-0.70, 0.36, 0.0)))
	desk.add_child(_make_box(Vector3(0.46, 0.72, 0.82), walnut, Vector3(0.70, 0.36, 0.0)))
	# Ultrawide monitor + stand
	desk.add_child(_make_box(Vector3(0.18, 0.16, 0.14), dark, Vector3(0.0, 0.88, -0.22)))
	desk.add_child(_make_box(Vector3(0.86, 0.40, 0.05), screen, Vector3(0.0, 1.08, -0.20)))
	# Warm executive desk lamp accent
	desk.add_child(_make_box(Vector3(0.14, 0.36, 0.14), dark, Vector3(0.68, 0.98, -0.20)))
	desk.add_child(_make_box(Vector3(0.24, 0.08, 0.18), amber, Vector3(0.64, 1.16, -0.16)))


static func _add_bookshelf(root: Node3D, pos: Vector3, yaw: float) -> void:
	var walnut := ProceduralMaterials.get_material("walnut_wood")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var gold := ProceduralMaterials.get_material("gold_metal")
	var book_colors: Array[Color] = [
		Color(0.62, 0.22, 0.18),
		Color(0.18, 0.32, 0.52),
		Color(0.72, 0.58, 0.28),
		Color(0.22, 0.38, 0.30),
	]

	var shelf := Node3D.new()
	shelf.name = "OfficeBookshelf"
	shelf.position = pos
	shelf.rotation.y = yaw
	root.add_child(shelf)

	# Open-front cabinet frame: thin back panel, left/right side panels, top cap
	shelf.add_child(_make_box(Vector3(1.36, 2.14, 0.05), dark, Vector3(0.0, 1.07, -0.18)))
	shelf.add_child(_make_box(Vector3(0.06, 2.14, 0.38), walnut, Vector3(-0.65, 1.07, 0.0)))
	shelf.add_child(_make_box(Vector3(0.06, 2.14, 0.38), walnut, Vector3(0.65, 1.07, 0.0)))
	shelf.add_child(_make_box(Vector3(1.36, 0.06, 0.38), walnut, Vector3(0.0, 2.11, 0.0)))
	shelf.add_child(_make_box(Vector3(1.36, 0.08, 0.38), dark, Vector3(0.0, 0.04, 0.0)))

	for s in 4:
		var sy: float = 0.28 + float(s) * 0.46
		shelf.add_child(_make_box(Vector3(1.24, 0.045, 0.36), walnut, Vector3(0.0, sy, 0.0)))
		if s == 3:
			shelf.add_child(_make_box(Vector3(0.16, 0.24, 0.16), gold, Vector3(0.32, sy + 0.14, 0.04)))
		for b in 4:
			var bx: float = -0.42 + float(b) * 0.14 + (0.10 if s % 2 == 1 else 0.0)
			var bh: float = 0.26 + float((s + b) % 3) * 0.04
			var bmat := ProceduralMaterials.make_colored_material(book_colors[(s + b) % book_colors.size()], 0.6, 0.05)
			shelf.add_child(_make_box(Vector3(0.08, bh, 0.24), bmat, Vector3(bx, sy + 0.02 + bh * 0.5, 0.04)))


static func _add_potted_plant(root: Node3D, pos: Vector3, scale_factor: float) -> void:
	var walnut := ProceduralMaterials.get_material("walnut_wood")
	var dark := ProceduralMaterials.get_material("dark_metal")
	var leaf := ProceduralMaterials.get_material("plant_leaf")

	var plant := Node3D.new()
	plant.name = "PottedPlant"
	plant.position = pos
	plant.scale = Vector3.ONE * scale_factor
	root.add_child(plant)

	var pot := MeshInstance3D.new()
	var pot_mesh := CylinderMesh.new()
	pot_mesh.top_radius = 0.26
	pot_mesh.bottom_radius = 0.20
	pot_mesh.height = 0.48
	pot.mesh = pot_mesh
	pot.material_override = walnut
	pot.position = Vector3(0.0, 0.24, 0.0)
	plant.add_child(pot)

	var rim := MeshInstance3D.new()
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = 0.275
	rim_mesh.bottom_radius = 0.275
	rim_mesh.height = 0.05
	rim.mesh = rim_mesh
	rim.material_override = dark
	rim.position = Vector3(0.0, 0.47, 0.0)
	plant.add_child(rim)

	var clusters: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.88, 0.0), "r": 0.30, "h": 0.62},
		{"pos": Vector3(-0.18, 0.74, 0.12), "r": 0.22, "h": 0.45},
		{"pos": Vector3(0.18, 0.78, -0.10), "r": 0.22, "h": 0.46},
	]
	for c in clusters:
		var foliage := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = float(c["r"])
		sph.height = float(c["h"])
		foliage.mesh = sph
		foliage.material_override = leaf
		foliage.position = c["pos"]
		plant.add_child(foliage)


static func _build_ceiling_accents(root: Node3D, hero_side: String) -> void:
	var dark := ProceduralMaterials.get_material("dark_metal")
	var warm_strip := ProceduralMaterials.make_colored_material(Color(1.0, 0.86, 0.64), 0.25, 0.0)
	warm_strip.emission_enabled = true
	warm_strip.emission = Color(1.0, 0.82, 0.52)
	warm_strip.emission_energy_multiplier = 1.6

	# Overhead architectural ceiling beam & recessed warm light strip
	var beam_y: float = FLOOR_TOP_Y + WALL_HEIGHT - 0.18
	root.add_child(_make_box(Vector3(11.2, 0.24, 0.42), dark, Vector3(0.8, beam_y, -2.1)))
	root.add_child(_make_box(Vector3(9.6, 0.06, 0.18), warm_strip, Vector3(0.8, beam_y - 0.13, -2.1)))

	# Warm ceiling accent OmniLight3D illuminating the showcase and office corner
	var warm_omni := OmniLight3D.new()
	warm_omni.name = "CeilingWarmAccentLight"
	warm_omni.position = Vector3(1.1 if hero_side == "right" else -1.2, 3.25, -1.6)
	warm_omni.light_color = Color(1.0, 0.84, 0.58)
	warm_omni.light_energy = 2.8
	warm_omni.omni_range = 12.0
	root.add_child(warm_omni)

	var corner_omni := OmniLight3D.new()
	corner_omni.name = "CornerWarmFillLight"
	corner_omni.position = Vector3(2.9 if hero_side == "right" else -3.0, 2.55, -3.2)
	corner_omni.light_color = Color(1.0, 0.78, 0.48)
	corner_omni.light_energy = 1.6
	corner_omni.omni_range = 8.5
	root.add_child(corner_omni)


static func _make_box(size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	return mi
