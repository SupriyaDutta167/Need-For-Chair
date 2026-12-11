class_name TrackCourse
extends Node3D

## Base procedural closed-circuit track builder & spatial query provider.
## Generates smooth continuous roadbed + side barriers + start/finish gantry + checkpoints + grid slots.
## Subclasses override _build_environment_details() to populate map-specific 3D props, lighting, and skyline.

var track_id: String = "corporate_office"
var waypoints: Array[Vector3] = []
var track_widths: Array[float] = []
var checkpoints: Array[Area3D] = []
var grid_transforms: Array[Transform3D] = []
var total_length: float = 1.0

var world_env: WorldEnvironment
var dir_light: DirectionalLight3D
var probes_root: Node3D

var _track_root: Node3D
var _props_root: Node3D
var _lights_root: Node3D


func build_track(
	control_points: Array[Dictionary],
	samples_per_segment: int = 8,
	floor_mat: Material = null,
	wall_mat: Material = null,
	curb_mat: Material = null,
	checkpoint_count: int = 10
) -> void:
	for child in get_children():
		child.queue_free()
	waypoints.clear()
	track_widths.clear()
	checkpoints.clear()
	grid_transforms.clear()

	_track_root = Node3D.new()
	_track_root.name = "TrackGeometry"
	add_child(_track_root)

	_props_root = Node3D.new()
	_props_root.name = "EnvironmentProps"
	add_child(_props_root)

	_lights_root = Node3D.new()
	_lights_root.name = "Lighting"
	add_child(_lights_root)

	probes_root = Node3D.new()
	probes_root.name = "ReflectionProbes"
	add_child(probes_root)

	_sample_closed_catmull(control_points, samples_per_segment)
	_build_road_and_walls(floor_mat, wall_mat, curb_mat)
	_build_checkpoints(checkpoint_count)
	_build_start_finish_gantry()
	_compute_starting_grid(6)
	_build_environment_details()


func _sample_closed_catmull(pts: Array[Dictionary], steps: int) -> void:
	var n := pts.size()
	total_length = 0.0
	var prev_pt := Vector3.ZERO
	var has_prev := false

	for i in n:
		var p0: Vector3 = pts[(i - 1 + n) % n]["pos"]
		var p1: Vector3 = pts[i]["pos"]
		var p2: Vector3 = pts[(i + 1) % n]["pos"]
		var p3: Vector3 = pts[(i + 2) % n]["pos"]

		var w1: float = float(pts[i].get("width", 11.0))
		var w2: float = float(pts[(i + 1) % n].get("width", 11.0))

		for s in steps:
			var t := float(s) / float(steps)
			var pos := _catmull_rom(p0, p1, p2, p3, t)
			var width := lerpf(w1, w2, t)
			waypoints.append(pos)
			track_widths.append(width)
			if has_prev:
				total_length += prev_pt.distance_to(pos)
			prev_pt = pos
			has_prev = true

	if waypoints.size() > 1:
		total_length += waypoints[waypoints.size() - 1].distance_to(waypoints[0])


func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * t +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _build_road_and_walls(floor_mat: Material, wall_mat: Material, curb_mat: Material) -> void:
	var n := waypoints.size()
	if n < 3:
		return

	var road_st := SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var wall_st := SurfaceTool.new()
	wall_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var curb_st := SurfaceTool.new()
	curb_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var v_accum := 0.0
	var wall_height := 1.45
	var curb_width := 0.45
	var curb_height := 0.14

	for i in n:
		var i_next := (i + 1) % n
		var p_a := waypoints[i]
		var p_b := waypoints[i_next]
		var w_a := track_widths[i] * 0.5
		var w_b := track_widths[i_next] * 0.5

		var dir_a := (waypoints[(i + 1) % n] - waypoints[(i - 1 + n) % n])
		dir_a.y = 0.0
		dir_a = dir_a.normalized()
		var right_a := dir_a.cross(Vector3.UP).normalized()

		var dir_b := (waypoints[(i_next + 1) % n] - waypoints[i])
		dir_b.y = 0.0
		dir_b = dir_b.normalized()
		var right_b := dir_b.cross(Vector3.UP).normalized()

		var seg_len := p_a.distance_to(p_b)
		var v0 := v_accum * 0.12
		var v1 := (v_accum + seg_len) * 0.12
		v_accum += seg_len

		var la := p_a - right_a * w_a
		var ra := p_a + right_a * w_a
		var lb := p_b - right_b * w_b
		var rb := p_b + right_b * w_b

		# Road Quad
		_add_quad(road_st, la, ra, rb, lb, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))

		# Left & Right Raised Curbs
		var l_curb_in_a := la
		var l_curb_out_a := la - right_a * curb_width + Vector3(0, curb_height, 0)
		var l_curb_in_b := lb
		var l_curb_out_b := lb - right_b * curb_width + Vector3(0, curb_height, 0)
		_add_quad(curb_st, l_curb_out_a, l_curb_in_a, l_curb_in_b, l_curb_out_b, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))

		var r_curb_in_a := ra
		var r_curb_out_a := ra + right_a * curb_width + Vector3(0, curb_height, 0)
		var r_curb_in_b := rb
		var r_curb_out_b := rb + right_b * curb_width + Vector3(0, curb_height, 0)
		_add_quad(curb_st, r_curb_in_a, r_curb_out_a, r_curb_out_b, r_curb_in_b, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))

		# Left & Right Inner Barrier Faces (facing inward toward track)
		var lw_bot_a := l_curb_out_a
		var lw_top_a := l_curb_out_a + Vector3(0, wall_height, 0)
		var lw_bot_b := l_curb_out_b
		var lw_top_b := l_curb_out_b + Vector3(0, wall_height, 0)
		_add_quad(wall_st, lw_top_a, lw_bot_a, lw_bot_b, lw_top_b, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))
		# Outer back face + top cap so walls look solid from outside
		var lw_back_bot_a := lw_bot_a - right_a * 0.45
		var lw_back_top_a := lw_top_a - right_a * 0.45
		var lw_back_bot_b := lw_bot_b - right_b * 0.45
		var lw_back_top_b := lw_top_b - right_b * 0.45
		_add_quad(wall_st, lw_back_top_a, lw_top_a, lw_top_b, lw_back_top_b, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))
		_add_quad(wall_st, lw_back_bot_a, lw_back_top_a, lw_back_top_b, lw_back_bot_b, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))

		var rw_bot_a := r_curb_out_a
		var rw_top_a := r_curb_out_a + Vector3(0, wall_height, 0)
		var rw_bot_b := r_curb_out_b
		var rw_top_b := r_curb_out_b + Vector3(0, wall_height, 0)
		_add_quad(wall_st, rw_bot_a, rw_top_a, rw_top_b, rw_bot_b, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))
		var rw_back_bot_a := rw_bot_a + right_a * 0.45
		var rw_back_top_a := rw_top_a + right_a * 0.45
		var rw_back_bot_b := rw_bot_b + right_b * 0.45
		var rw_back_top_b := rw_top_b + right_b * 0.45
		_add_quad(wall_st, rw_top_a, rw_back_top_a, rw_back_top_b, rw_top_b, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))
		_add_quad(wall_st, rw_back_top_a, rw_back_bot_a, rw_back_bot_b, rw_back_top_b, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))

	road_st.generate_normals()
	wall_st.generate_normals()
	curb_st.generate_normals()

	var road_mesh := road_st.commit()
	var wall_mesh := wall_st.commit()
	var curb_mesh := curb_st.commit()

	# Floor static body (Layer 1)
	var floor_body := StaticBody3D.new()
	floor_body.name = "TrackFloorBody"
	floor_body.collision_layer = 1 << 0
	floor_body.collision_mask = 0
	_track_root.add_child(floor_body)

	var road_mi := MeshInstance3D.new()
	road_mi.mesh = road_mesh
	road_mi.material_override = floor_mat if floor_mat else ProceduralMaterials.get_material("track_asphalt")
	floor_body.add_child(road_mi)

	var floor_col := CollisionShape3D.new()
	floor_col.shape = road_mesh.create_trimesh_shape()
	floor_body.add_child(floor_col)

	# Curb visual + floor collision
	var curb_mi := MeshInstance3D.new()
	curb_mi.mesh = curb_mesh
	curb_mi.material_override = curb_mat if curb_mat else ProceduralMaterials.get_material("hazard_stripe")
	floor_body.add_child(curb_mi)

	var curb_col := CollisionShape3D.new()
	curb_col.shape = curb_mesh.create_trimesh_shape()
	floor_body.add_child(curb_col)

	# Wall static body (Layer 2)
	var wall_body := StaticBody3D.new()
	wall_body.name = "TrackWallsBody"
	wall_body.collision_layer = 1 << 1
	wall_body.collision_mask = 0
	_track_root.add_child(wall_body)

	var wall_mi := MeshInstance3D.new()
	wall_mi.mesh = wall_mesh
	wall_mi.material_override = wall_mat if wall_mat else ProceduralMaterials.get_material("cubicle_fabric")
	wall_body.add_child(wall_mi)

	var wall_col := CollisionShape3D.new()
	wall_col.shape = wall_mesh.create_trimesh_shape()
	wall_body.add_child(wall_col)


func _add_quad(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2
) -> void:
	# Godot 4 clockwise winding for front-facing normals
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvd); st.add_vertex(d)
	st.set_uv(uvc); st.add_vertex(c)

	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uvb); st.add_vertex(b)


func _build_checkpoints(count: int) -> void:
	var n := waypoints.size()
	for idx in count:
		var wp_idx := int(floor(float(idx) * float(n) / float(count))) % n
		var pos := waypoints[wp_idx]
		var next_pos := waypoints[(wp_idx + 1) % n]
		var fwd := (next_pos - pos)
		fwd.y = 0.0
		fwd = fwd.normalized()
		var w := track_widths[wp_idx]

		var area := Area3D.new()
		area.name = "Checkpoint_%d" % idx
		area.collision_layer = 1 << 5 # Layer 6: Checkpoints
		area.collision_mask = 1 << 2  # Layer 3: Racers
		area.set_meta("checkpoint_index", idx)
		area.position = pos + Vector3(0.0, 1.5, 0.0)
		area.look_at_from_position(area.position, area.position + fwd, Vector3.UP)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(w + 2.5, 5.0, 2.8)
		col.shape = box
		area.add_child(col)

		# Subtle illuminated floor gate markers on edges (skip idx 0 which has the Start/Finish Gantry)
		if idx > 0:
			for s in [-1.0, 1.0]:
				var pylon := MeshInstance3D.new()
				var pbox := BoxMesh.new()
				pbox.size = Vector3(0.28, 2.2, 0.28)
				pylon.mesh = pbox
				pylon.material_override = ProceduralMaterials.get_material("neon_cyan")
				pylon.position = Vector3(s * (w * 0.5 + 0.35), -0.4, 0.0)
				area.add_child(pylon)

		_track_root.add_child(area)
		checkpoints.append(area)


func _build_start_finish_gantry() -> void:
	if waypoints.size() < 2:
		return
	var pos := waypoints[0]
	var fwd := (waypoints[1] - pos)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var w := track_widths[0]

	var gantry := Node3D.new()
	gantry.name = "StartFinishGantry"
	gantry.position = pos
	gantry.look_at_from_position(pos, pos + fwd, Vector3.UP)
	_track_root.add_child(gantry)

	var dark_mat := ProceduralMaterials.get_material("dark_metal")
	var amber_mat := ProceduralMaterials.get_material("neon_amber")
	var white_mat := ProceduralMaterials.make_colored_material(Color(0.95, 0.95, 0.96), 0.3, 0.05)
	var black_mat := ProceduralMaterials.make_colored_material(Color(0.06, 0.06, 0.08), 0.4, 0.1)

	# Pillars
	for s in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pmesh := BoxMesh.new()
		pmesh.size = Vector3(0.6, 5.2, 0.6)
		pillar.mesh = pmesh
		pillar.material_override = dark_mat
		pillar.position = Vector3(s * (w * 0.5 + 0.5), 2.6, 0.0)
		gantry.add_child(pillar)

		var strip := MeshInstance3D.new()
		var smesh := BoxMesh.new()
		smesh.size = Vector3(0.18, 4.4, 0.66)
		strip.mesh = smesh
		strip.material_override = amber_mat
		strip.position = Vector3(s * (w * 0.5 + 0.5), 2.6, 0.0)
		gantry.add_child(strip)

	# Overhead Arch Beam
	var beam := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(w + 1.8, 1.05, 0.95)
	beam.mesh = bmesh
	beam.material_override = dark_mat
	beam.position = Vector3(0.0, 5.1, 0.0)
	gantry.add_child(beam)

	var neon_bar := MeshInstance3D.new()
	var nmesh := BoxMesh.new()
	nmesh.size = Vector3(w + 1.2, 0.22, 1.02)
	neon_bar.mesh = nmesh
	neon_bar.material_override = amber_mat
	neon_bar.position = Vector3(0.0, 4.65, 0.0)
	gantry.add_child(neon_bar)

	# Checkered finish line on the floor
	var checker_count := int(w / 0.8)
	var start_x := -w * 0.5 + 0.4
	for c in checker_count:
		for r in 2:
			var tile := MeshInstance3D.new()
			var tmesh := BoxMesh.new()
			tmesh.size = Vector3(0.78, 0.02, 0.78)
			tile.mesh = tmesh
			tile.material_override = white_mat if ((c + r) % 2 == 0) else black_mat
			tile.position = Vector3(start_x + float(c) * 0.8, 0.015, -0.4 + float(r) * 0.8)
			gantry.add_child(tile)


func _compute_starting_grid(slot_count: int) -> void:
	var n := waypoints.size()
	for i in slot_count:
		var back_steps := 2 + (i / 2) * 2
		var wp_idx := (n - back_steps) % n
		var next_idx := (wp_idx + 1) % n
		var center := waypoints[wp_idx]
		var fwd := (waypoints[next_idx] - center)
		fwd.y = 0.0
		fwd = fwd.normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var side := -1.8 if (i % 2 == 0) else 1.8
		var pos := center + right * side + Vector3(0.0, 0.12, 0.0)
		var xf := Transform3D(Basis.looking_at(fwd, Vector3.UP), pos)
		grid_transforms.append(xf)


func get_waypoint_direction(wp_idx: int) -> Vector3:
	var n := waypoints.size()
	var a := waypoints[wp_idx % n]
	var b := waypoints[(wp_idx + 1) % n]
	var d := b - a
	d.y = 0.0
	return d.normalized() if d.length_squared() > 0.001 else Vector3.FORWARD


func find_nearest_waypoint(world_pos: Vector3) -> int:
	var best_idx := 0
	var best_dist := INF
	for i in waypoints.size():
		var d := world_pos.distance_squared_to(waypoints[i])
		if d < best_dist:
			best_dist = d
			best_idx = i
	return best_idx


func _build_environment_details() -> void:
	# Overridden by subclasses
	pass
