class_name RealisticCharacterBuilder
extends Object

## Procedural AAA Realistic Humanoid Employee Builder.
## Follows `blender-skills-character-artist` standards:
## - 7.5-8 head adult proportions (broad shoulder girdle, tapered ribcage/waist, hip-to-knee-to-ankle ratios)
## - Recessed eye sockets, brow ridge, nose bridge, brow-to-nose ear alignment, fuller lower lip
## - Quad-loop lofted anatomical surfaces (smooth normals) with separate layered clothing meshes
##   (shirt, collar, tie, optional suit jacket, trousers, knee/elbow caps, sculpted hands & dress shoes).

const APPEARANCE_PRESETS := {
	"alex_mercer": {
		"skin": Color(0.84, 0.65, 0.52),
		"hair_color": Color(0.16, 0.11, 0.08),
		"hair_style": "swept",
		"eye_color": Color(0.18, 0.34, 0.52),
		"pants": Color(0.11, 0.13, 0.17),
		"jacket": false,
		"shades": false,
		"glasses": false,
	},
	"derek_vance": {
		"skin": Color(0.76, 0.56, 0.43),
		"hair_color": Color(0.09, 0.08, 0.08),
		"hair_style": "pompadour",
		"eye_color": Color(0.20, 0.24, 0.18),
		"pants": Color(0.09, 0.10, 0.14),
		"jacket": true,
		"shades": true,
		"glasses": false,
	},
	"maya_chen": {
		"skin": Color(0.87, 0.72, 0.58),
		"hair_color": Color(0.07, 0.07, 0.09),
		"hair_style": "bob",
		"eye_color": Color(0.14, 0.10, 0.08),
		"pants": Color(0.12, 0.14, 0.20),
		"jacket": false,
		"shades": false,
		"glasses": true,
	},
	"liam_brooks": {
		"skin": Color(0.42, 0.26, 0.18),
		"hair_color": Color(0.06, 0.05, 0.05),
		"hair_style": "fade",
		"eye_color": Color(0.12, 0.08, 0.06),
		"pants": Color(0.13, 0.14, 0.16),
		"jacket": false,
		"shades": false,
		"glasses": false,
	},
	"ceo_sterling": {
		"skin": Color(0.82, 0.64, 0.52),
		"hair_color": Color(0.58, 0.60, 0.64),
		"hair_style": "parted",
		"eye_color": Color(0.24, 0.36, 0.48),
		"pants": Color(0.07, 0.07, 0.09),
		"jacket": true,
		"shades": true,
		"glasses": false,
	},
}


static func get_appearance(key: String, tier: int) -> Dictionary:
	var base: Dictionary = APPEARANCE_PRESETS.get(key, APPEARANCE_PRESETS["alex_mercer"]).duplicate()
	if tier >= 3:
		base["jacket"] = true
	return base


static func build_driver(
	parent_seat: Node3D,
	cushion_h: float,
	seat_w: float,
	shirt_color: Color,
	tie_color: Color,
	appearance: Dictionary
) -> Dictionary:
	var skin_col: Color = appearance.get("skin", Color(0.84, 0.65, 0.52))
	var hair_col: Color = appearance.get("hair_color", Color(0.15, 0.10, 0.08))
	var eye_col: Color = appearance.get("eye_color", Color(0.18, 0.34, 0.52))
	var pants_col: Color = appearance.get("pants", Color(0.11, 0.13, 0.17))
	var hair_style := str(appearance.get("hair_style", "swept"))
	var has_jacket := bool(appearance.get("jacket", false))
	var has_shades := bool(appearance.get("shades", false))
	var has_glasses := bool(appearance.get("glasses", false))

	var mat_skin := _skin_mat(skin_col)
	var mat_shirt := ProceduralMaterials.make_colored_material(shirt_color, 0.72, 0.02)
	var mat_tie := ProceduralMaterials.make_colored_material(tie_color, 0.42, 0.08)
	var mat_pants := ProceduralMaterials.make_colored_material(pants_col, 0.76, 0.03)
	var mat_hair := ProceduralMaterials.make_colored_material(hair_col, 0.52, 0.08)
	var mat_shoe := ProceduralMaterials.make_colored_material(Color(0.06, 0.06, 0.07), 0.24, 0.28)
	var mat_jacket := ProceduralMaterials.make_colored_material(Color(0.08, 0.09, 0.12), 0.54, 0.08)
	var mat_belt := ProceduralMaterials.make_colored_material(Color(0.12, 0.08, 0.06), 0.32, 0.18)
	var mat_watch := ProceduralMaterials.get_material("brushed_metal")

	var char_root := Node3D.new()
	char_root.name = "EmployeeDriver"
	char_root.position = Vector3(0.0, cushion_h + 0.025, 0.02)
	parent_seat.add_child(char_root)

	# 1. Anatomical Pelvis / Seated Hips (lofted smooth oval ring)
	var pelvis_rings := [
		{"y": 0.0, "rx": 0.145, "rz": 0.115, "cz": 0.02},
		{"y": 0.055, "rx": 0.155, "rz": 0.122, "cz": 0.02},
		{"y": 0.115, "rx": 0.142, "rz": 0.105, "cz": 0.025},
	]
	char_root.add_child(_loft_rings(pelvis_rings, 14, mat_pants))
	# Belt + metallic buckle
	char_root.add_child(_loft_rings([
		{"y": 0.105, "rx": 0.145, "rz": 0.108, "cz": 0.025},
		{"y": 0.135, "rx": 0.145, "rz": 0.108, "cz": 0.025},
	], 14, mat_belt))
	char_root.add_child(_box(Vector3(0.048, 0.034, 0.018), mat_watch, Vector3(0.0, 0.12, -0.086)))

	# 2. Articulated Legs (Hip -> Sculpted Thigh -> Knee Cap + Pivot -> Tapered Calf -> Sculpted Shoe)
	var left_leg: Node3D
	var right_leg: Node3D
	var left_knee: Node3D
	var right_knee: Node3D

	for idx in 2:
		var s := -1.0 if idx == 0 else 1.0
		var leg_pivot := Node3D.new()
		leg_pivot.position = Vector3(s * 0.105, 0.06, -0.05)
		char_root.add_child(leg_pivot)
		if idx == 0:
			left_leg = leg_pivot
		else:
			right_leg = leg_pivot

		# Lofted thigh along forward-down vector from (0,0,0) to knee (0, -0.09, -0.25)
		var thigh_rings := [
			{"pos": Vector3(0.0, 0.0, 0.02), "rx": 0.072, "ry": 0.074},
			{"pos": Vector3(0.0, -0.04, -0.12), "rx": 0.066, "ry": 0.068},
			{"pos": Vector3(0.0, -0.09, -0.25), "rx": 0.054, "ry": 0.056},
		]
		leg_pivot.add_child(_loft_limb(thigh_rings, 12, mat_pants))

		# Knee pivot + smooth knee sphere cap (prevents joint gaps during sprint!)
		var knee_pivot := Node3D.new()
		knee_pivot.position = Vector3(0.0, -0.09, -0.25)
		leg_pivot.add_child(knee_pivot)
		if idx == 0:
			left_knee = knee_pivot
		else:
			right_knee = knee_pivot

		knee_pivot.add_child(_sphere(0.054, mat_pants, Vector3.ZERO))

		# Tapered calf/shin down to ankle
		var shin_rings := [
			{"pos": Vector3(0.0, 0.0, 0.0), "rx": 0.052, "ry": 0.054},
			{"pos": Vector3(0.0, -0.14, -0.015), "rx": 0.048, "ry": 0.050},
			{"pos": Vector3(0.0, -0.29, -0.025), "rx": 0.036, "ry": 0.038},
		]
		knee_pivot.add_child(_loft_limb(shin_rings, 12, mat_pants))

		# Sculpted dress shoe (ankle cuff, heel, tapered toe)
		var shoe_root := Node3D.new()
		shoe_root.position = Vector3(0.0, -0.315, -0.03)
		knee_pivot.add_child(shoe_root)
		shoe_root.add_child(_loft_rings([
			{"y": -0.035, "rx": 0.048, "rz": 0.095, "cz": -0.035},
			{"y": 0.0, "rx": 0.045, "rz": 0.088, "cz": -0.030},
			{"y": 0.035, "rx": 0.036, "rz": 0.048, "cz": 0.0},
		], 12, mat_shoe))

	# 3. Torso Pivot (Anatomical Waist -> Ribcage -> Broad Shoulders)
	var torso_pivot := Node3D.new()
	torso_pivot.position = Vector3(0.0, 0.115, 0.025)
	char_root.add_child(torso_pivot)

	# Dress shirt torso (8-head width proportion: shoulders ~2.1x head width)
	var shirt_rings := [
		{"y": 0.0, "rx": 0.142, "rz": 0.102, "cz": 0.0},
		{"y": 0.14, "rx": 0.138, "rz": 0.098, "cz": -0.005},  # Tapered waist
		{"y": 0.29, "rx": 0.172, "rz": 0.115, "cz": -0.012},  # Chest / ribcage
		{"y": 0.40, "rx": 0.188, "rz": 0.106, "cz": -0.005},  # Broad shoulder girdle
		{"y": 0.44, "rx": 0.072, "rz": 0.068, "cz": 0.0},     # Collar base
	]
	torso_pivot.add_child(_loft_rings(shirt_rings, 16, mat_shirt))

	# Shirt collar V-folds & Windsor-knotted necktie
	for s: float in [-1.0, 1.0]:
		var collar := _box(Vector3(0.062, 0.042, 0.055), mat_shirt, Vector3(s * 0.042, 0.43, -0.042))
		collar.rotation = Vector3(0.28, -s * 0.32, s * 0.25)
		torso_pivot.add_child(collar)

	var tie_knot := _box(Vector3(0.040, 0.042, 0.032), mat_tie, Vector3(0.0, 0.405, -0.105))
	torso_pivot.add_child(tie_knot)
	var tie_blade := _loft_rings([
		{"y": 0.13, "rx": 0.028, "rz": 0.010, "cz": -0.116},
		{"y": 0.28, "rx": 0.022, "rz": 0.010, "cz": -0.132},
		{"y": 0.39, "rx": 0.015, "rz": 0.010, "cz": -0.112},
	], 8, mat_tie)
	torso_pivot.add_child(tie_blade)

	# Separate Outer Suit Jacket (for Manager / CEO / Derek)
	if has_jacket:
		for s: float in [-1.0, 1.0]:
			var side := _box(Vector3(0.115, 0.41, 0.225), mat_jacket, Vector3(s * 0.125, 0.22, -0.005))
			torso_pivot.add_child(side)
			var lapel := _box(Vector3(0.048, 0.24, 0.022), mat_jacket, Vector3(s * 0.068, 0.30, -0.112))
			lapel.rotation.z = -s * 0.16
			torso_pivot.add_child(lapel)
		var back_panel := _box(Vector3(0.32, 0.41, 0.045), mat_jacket, Vector3(0.0, 0.22, 0.095))
		torso_pivot.add_child(back_panel)

	# 4. Head Pivot (Neck + Sculpted Cranium/Jaw + Orbital Eye Sockets + Nose + Ears + Lips + Hair)
	var head_pivot := Node3D.new()
	head_pivot.position = Vector3(0.0, 0.44, -0.005)
	torso_pivot.add_child(head_pivot)

	# Anatomical neck
	head_pivot.add_child(_loft_rings([
		{"y": -0.01, "rx": 0.056, "rz": 0.056, "cz": 0.0},
		{"y": 0.07, "rx": 0.050, "rz": 0.052, "cz": -0.004},
	], 12, mat_skin))

	# Sculpted head: jawline -> cheekbones -> brow -> cranium dome
	var head_rings := [
		{"y": 0.06, "rx": 0.042, "rz": 0.055, "cz": -0.032},   # Chin
		{"y": 0.10, "rx": 0.072, "rz": 0.088, "cz": -0.018},   # Jawline / mouth
		{"y": 0.15, "rx": 0.088, "rz": 0.100, "cz": -0.012},   # Cheekbones / nose base
		{"y": 0.20, "rx": 0.094, "rz": 0.105, "cz": -0.006},   # Brow ridge / temples
		{"y": 0.25, "rx": 0.088, "rz": 0.098, "cz": 0.002},    # Upper forehead
		{"y": 0.29, "rx": 0.052, "rz": 0.062, "cz": 0.005},    # Crown
	]
	head_pivot.add_child(_loft_rings(head_rings, 18, mat_skin))

	# Brow ridge & recessed eye sockets
	var brow := _box(Vector3(0.115, 0.020, 0.032), mat_skin, Vector3(0.0, 0.202, -0.100))
	head_pivot.add_child(brow)

	# Nose (bridge width matches inner eye distance per facial-topology.md)
	var nose_bridge := _box(Vector3(0.022, 0.048, 0.032), mat_skin, Vector3(0.0, 0.168, -0.108))
	nose_bridge.rotation.x = -0.22
	head_pivot.add_child(nose_bridge)
	var nose_tip := _sphere(0.016, mat_skin, Vector3(0.0, 0.148, -0.120))
	head_pivot.add_child(nose_tip)

	# Ears aligned from brow (~0.20) to nose base (~0.145)
	for s: float in [-1.0, 1.0]:
		var ear := _sphere(0.024, mat_skin, Vector3(s * 0.092, 0.170, -0.005))
		ear.scale = Vector3(0.45, 1.15, 0.72)
		head_pivot.add_child(ear)

	# Eyes (sclera + colored iris + pupil) & eyebrows
	var mat_sclera := ProceduralMaterials.make_colored_material(Color(0.95, 0.96, 0.98), 0.18, 0.0)
	var mat_iris := ProceduralMaterials.make_colored_material(eye_col, 0.15, 0.05)
	var mat_pupil := ProceduralMaterials.make_colored_material(Color(0.04, 0.04, 0.05), 0.10, 0.0)
	for s: float in [-1.0, 1.0]:
		var ex: float = s * 0.033
		var sclera := _sphere(0.015, mat_sclera, Vector3(ex, 0.184, -0.098))
		sclera.scale = Vector3(1.15, 0.80, 0.65)
		head_pivot.add_child(sclera)
		var iris := _sphere(0.009, mat_iris, Vector3(ex, 0.184, -0.106))
		iris.scale = Vector3(1.0, 1.0, 0.45)
		head_pivot.add_child(iris)
		var pupil := _sphere(0.0045, mat_pupil, Vector3(ex, 0.184, -0.109))
		head_pivot.add_child(pupil)

		var eyebrow := _box(Vector3(0.036, 0.009, 0.014), mat_hair, Vector3(ex, 0.206, -0.112))
		eyebrow.rotation.z = -s * 0.08
		head_pivot.add_child(eyebrow)

	# Lips (lower lip fuller than upper per facial-topology.md)
	var lip_mat := ProceduralMaterials.make_colored_material(skin_col.darkened(0.22), 0.45, 0.02)
	head_pivot.add_child(_box(Vector3(0.044, 0.008, 0.016), lip_mat, Vector3(0.0, 0.116, -0.105)))
	head_pivot.add_child(_box(Vector3(0.038, 0.011, 0.018), lip_mat, Vector3(0.0, 0.106, -0.104)))

	# Hair styles (separate sculpted hair meshes)
	_build_hair(head_pivot, hair_style, mat_hair)

	# Optional glasses / sunglasses
	if has_shades or has_glasses:
		var frame_mat := ProceduralMaterials.make_colored_material(Color(0.08, 0.09, 0.11), 0.18, 0.78)
		var lens_mat := ProceduralMaterials.make_colored_material(
			Color(0.04, 0.05, 0.08) if has_shades else Color(0.75, 0.88, 0.98, 0.35),
			0.08,
			0.85 if has_shades else 0.15
		)
		if not has_shades:
			lens_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for s: float in [-1.0, 1.0]:
			head_pivot.add_child(_box(Vector3(0.044, 0.026, 0.012), lens_mat, Vector3(s * 0.034, 0.184, -0.118)))
			head_pivot.add_child(_box(Vector3(0.008, 0.008, 0.095), frame_mat, Vector3(s * 0.068, 0.186, -0.072)))
		head_pivot.add_child(_box(Vector3(0.024, 0.006, 0.010), frame_mat, Vector3(0.0, 0.188, -0.118)))

	# 5. Sculpted Arms + Elbow Caps + Forearms + Hands
	var arm_x := seat_w * 0.5 + 0.02
	var left_arm: Node3D
	var right_arm: Node3D
	var arm_mat := mat_jacket if has_jacket else mat_shirt

	for idx in 2:
		var s := -1.0 if idx == 0 else 1.0
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(s * 0.195, 0.385, -0.005)
		torso_pivot.add_child(arm_pivot)
		if idx == 0:
			left_arm = arm_pivot
		else:
			right_arm = arm_pivot

		# Deltoid shoulder cap
		arm_pivot.add_child(_sphere(0.056, arm_mat, Vector3.ZERO))

		var elbow_pos := Vector3(s * 0.055, -0.195, -0.035)
		arm_pivot.add_child(_loft_limb([
			{"pos": Vector3.ZERO, "rx": 0.050, "ry": 0.050},
			{"pos": elbow_pos * 0.5, "rx": 0.044, "ry": 0.044},
			{"pos": elbow_pos, "rx": 0.038, "ry": 0.038},
		], 10, arm_mat))
		arm_pivot.add_child(_sphere(0.038, arm_mat, elbow_pos))

		var wrist_pos := Vector3(s * (arm_x - 0.195), -0.225, -0.22)
		arm_pivot.add_child(_loft_limb([
			{"pos": elbow_pos, "rx": 0.038, "ry": 0.038},
			{"pos": elbow_pos.lerp(wrist_pos, 0.5), "rx": 0.034, "ry": 0.034},
			{"pos": wrist_pos, "rx": 0.028, "ry": 0.026},
		], 10, arm_mat))

		# Wristwatch on left arm
		if idx == 0:
			arm_pivot.add_child(_box(Vector3(0.062, 0.062, 0.024), mat_watch, wrist_pos.lerp(elbow_pos, 0.10)))

		# Sculpted palm + thumb
		var hand_pos := wrist_pos + Vector3(0.0, -0.008, -0.042)
		var palm := _box(Vector3(0.048, 0.032, 0.072), mat_skin, hand_pos)
		arm_pivot.add_child(palm)
		var thumb := _box(Vector3(0.020, 0.020, 0.036), mat_skin, hand_pos + Vector3(-s * 0.026, 0.008, 0.012))
		arm_pivot.add_child(thumb)

	return {
		"char_root": char_root,
		"torso_pivot": torso_pivot,
		"head_pivot": head_pivot,
		"left_arm": left_arm,
		"right_arm": right_arm,
		"left_leg": left_leg,
		"right_leg": right_leg,
		"left_knee": left_knee,
		"right_knee": right_knee,
	}


static func _build_hair(head_pivot: Node3D, style: String, mat_hair: Material) -> void:
	# Base cranial hair cap covering back and crown
	var cap_rings := [
		{"y": 0.16, "rx": 0.095, "rz": 0.098, "cz": 0.016},
		{"y": 0.22, "rx": 0.100, "rz": 0.108, "cz": 0.006},
		{"y": 0.27, "rx": 0.092, "rz": 0.100, "cz": 0.006},
		{"y": 0.305, "rx": 0.048, "rz": 0.055, "cz": 0.008},
	]
	head_pivot.add_child(_loft_rings(cap_rings, 16, mat_hair))

	match style:
		"pompadour":
			var wave := _sphere(0.068, mat_hair, Vector3(0.0, 0.285, -0.048))
			wave.scale = Vector3(1.15, 0.65, 1.35)
			head_pivot.add_child(wave)
		"bob":
			for s: float in [-1.0, 1.0]:
				var side_lock := _box(Vector3(0.036, 0.165, 0.095), mat_hair, Vector3(s * 0.088, 0.175, 0.045))
				side_lock.rotation.z = -s * 0.08
				head_pivot.add_child(side_lock)
			var back_bob := _box(Vector3(0.18, 0.175, 0.065), mat_hair, Vector3(0.0, 0.175, 0.082))
			head_pivot.add_child(back_bob)
		"fade":
			var top := _box(Vector3(0.145, 0.036, 0.165), mat_hair, Vector3(0.0, 0.292, -0.008))
			head_pivot.add_child(top)
		"parted":
			var crest := _sphere(0.060, mat_hair, Vector3(-0.022, 0.275, -0.032))
			crest.scale = Vector3(1.3, 0.55, 1.45)
			head_pivot.add_child(crest)
		_:
			# "swept"
			var fringe := _sphere(0.062, mat_hair, Vector3(0.015, 0.272, -0.042))
			fringe.scale = Vector3(1.35, 0.52, 1.25)
			head_pivot.add_child(fringe)


static func _skin_mat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.58
	mat.metallic = 0.02
	return mat


static func _loft_rings(rings: Array, segments: int, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var ring_verts: Array = []
	for r in rings:
		var y: float = float(r["y"])
		var rx: float = float(r["rx"])
		var rz: float = float(r["rz"])
		var cz: float = float(r.get("cz", 0.0))
		var pts: Array[Vector3] = []
		for i in segments:
			var ang := (TAU * float(i)) / float(segments)
			pts.append(Vector3(cos(ang) * rx, y, cz + sin(ang) * rz))
		ring_verts.append(pts)

	for r_idx in rings.size() - 1:
		var a_pts: Array = ring_verts[r_idx]
		var b_pts: Array = ring_verts[r_idx + 1]
		for i in segments:
			var i_next := (i + 1) % segments
			var a0: Vector3 = a_pts[i]
			var a1: Vector3 = a_pts[i_next]
			var b0: Vector3 = b_pts[i]
			var b1: Vector3 = b_pts[i_next]
			# Clockwise outward facing winding
			st.add_vertex(a0); st.add_vertex(a1); st.add_vertex(b1)
			st.add_vertex(a0); st.add_vertex(b1); st.add_vertex(b0)

	# Cap bottom & top
	var bot_center := Vector3(0.0, float(rings[0]["y"]), float(rings[0].get("cz", 0.0)))
	var bot_pts: Array = ring_verts[0]
	for i in segments:
		var i_next := (i + 1) % segments
		st.add_vertex(bot_center); st.add_vertex(bot_pts[i_next]); st.add_vertex(bot_pts[i])

	var top_ring: Dictionary = rings[rings.size() - 1]
	var top_center := Vector3(0.0, float(top_ring["y"]), float(top_ring.get("cz", 0.0)))
	var top_pts: Array = ring_verts[ring_verts.size() - 1]
	for i in segments:
		var i_next := (i + 1) % segments
		st.add_vertex(top_center); st.add_vertex(top_pts[i]); st.add_vertex(top_pts[i_next])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func _loft_limb(sections: Array, segments: int, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var ring_verts: Array = []
	for idx in sections.size():
		var sec: Dictionary = sections[idx]
		var p: Vector3 = sec["pos"]
		var rx: float = float(sec["rx"])
		var ry: float = float(sec["ry"])
		var tangent := Vector3.DOWN
		if idx < sections.size() - 1:
			tangent = (sections[idx + 1]["pos"] - p).normalized()
		elif idx > 0:
			tangent = (p - sections[idx - 1]["pos"]).normalized()
		var up_ref := Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var side := tangent.cross(up_ref).normalized()
		var ortho := tangent.cross(side).normalized()

		var pts: Array[Vector3] = []
		for i in segments:
			var ang := (TAU * float(i)) / float(segments)
			pts.append(p + side * (cos(ang) * rx) + ortho * (sin(ang) * ry))
		ring_verts.append(pts)

	for r_idx in sections.size() - 1:
		var a_pts: Array = ring_verts[r_idx]
		var b_pts: Array = ring_verts[r_idx + 1]
		for i in segments:
			var i_next := (i + 1) % segments
			var a0: Vector3 = a_pts[i]
			var a1: Vector3 = a_pts[i_next]
			var b0: Vector3 = b_pts[i]
			var b1: Vector3 = b_pts[i_next]
			st.add_vertex(a0); st.add_vertex(b0); st.add_vertex(b1)
			st.add_vertex(a0); st.add_vertex(b1); st.add_vertex(a1)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func _box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	return mi


static func _sphere(rad: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = rad
	s.height = rad * 2.0
	s.radial_segments = 14
	s.rings = 10
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	return mi
