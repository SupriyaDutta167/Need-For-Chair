class_name OfficeDoor
extends Node3D

## Swinging glass-and-aluminum office double-door portal placed at room transitions.
## Chairs burst straight through with zero blocking collision across the opening;
## an Area3D trigger swings both leaves open ahead of the racer and smoothly closes them afterward.

@export var door_width: float = 11.0
@export var door_height: float = 4.0
@export var room_label: String = "CUBICLE BULLPEN"

var _left_hinge: Node3D
var _right_hinge: Node3D
var _trigger_area: Area3D
var _door_tween: Tween
var _close_timer: float = 0.0
var _is_open: bool = false
var _open_dir: float = 0.0


func _ready() -> void:
	_build_archway()
	_build_leaves()
	_build_trigger()


func _process(delta: float) -> void:
	if not _is_open:
		return
	_close_timer -= delta
	if _close_timer <= 0.0 and _trigger_area != null and _trigger_area.get_overlapping_bodies().is_empty():
		_is_open = false
		_open_dir = 0.0
		_tween_doors(0.0, 0.0, 0.60, Tween.TRANS_SINE, Tween.EASE_IN_OUT)


func _build_archway() -> void:
	var dark := ProceduralMaterials.get_material("dark_metal")
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var drywall := ProceduralMaterials.get_material("drywall_office")
	var neon := ProceduralMaterials.get_material("neon_cyan")

	const CEILING_Y := 6.2
	var half_w := door_width * 0.5
	var jamb_x := half_w + 0.25

	# Left & right dark-metal jamb pillars outside the clear opening (no blocking physics)
	for s in [-1.0, 1.0]:
		add_child(_box_mesh(Vector3(0.50, CEILING_Y, 0.65), dark, Vector3(s * jamb_x, CEILING_Y * 0.5, 0.0)))
		add_child(_box_mesh(Vector3(0.08, door_height, 0.52), metal, Vector3(s * (half_w + 0.02), door_height * 0.5, 0.0)))

	# Overhead transom wall header bridging from door_height up to the 6.2m ceiling
	var header_h := maxf(0.4, CEILING_Y - door_height)
	var header_y := door_height + header_h * 0.5
	add_child(_box_mesh(Vector3(door_width + 1.0, header_h, 0.55), drywall, Vector3(0.0, header_y, 0.0)))

	# Top door-frame crossbar and glowing accent neon strip
	add_child(_box_mesh(Vector3(door_width + 0.6, 0.16, 0.64), dark, Vector3(0.0, door_height + 0.08, 0.0)))
	add_child(_box_mesh(Vector3(door_width + 0.2, 0.12, 0.68), neon, Vector3(0.0, door_height + 0.20, 0.0)))

	# Dark backing plaque for crisp illuminated room nameplate on both sides
	var plaque_w := minf(door_width - 1.2, 8.6)
	var plaque_y := door_height + header_h * 0.56
	add_child(_box_mesh(Vector3(plaque_w, 0.96, 0.64), dark, Vector3(0.0, plaque_y, 0.0)))

	# Illuminated Label3D on front (+Z, facing approaching racers) and back (-Z)
	for side_z in [1.0, -1.0]:
		var lbl := Label3D.new()
		lbl.text = room_label
		lbl.font_size = 84
		lbl.pixel_size = 0.0085
		lbl.uppercase = true
		lbl.shaded = false
		lbl.modulate = Color(0.92, 0.98, 1.0)
		lbl.outline_modulate = Color(0.03, 0.08, 0.16)
		lbl.outline_size = 10
		lbl.position = Vector3(0.0, plaque_y, side_z * 0.34)
		lbl.rotation.y = 0.0 if side_z > 0.0 else PI
		add_child(lbl)


func _build_leaves() -> void:
	var half_w := door_width * 0.5
	var leaf_w := half_w - 0.06
	var leaf_h := door_height - 0.08

	_left_hinge = Node3D.new()
	_left_hinge.name = "LeftHinge"
	_left_hinge.position = Vector3(-half_w, 0.0, 0.0)
	add_child(_left_hinge)
	_populate_leaf(_left_hinge, 1.0, leaf_w, leaf_h)

	_right_hinge = Node3D.new()
	_right_hinge.name = "RightHinge"
	_right_hinge.position = Vector3(half_w, 0.0, 0.0)
	add_child(_right_hinge)
	_populate_leaf(_right_hinge, -1.0, leaf_w, leaf_h)


func _populate_leaf(hinge: Node3D, dir_to_center: float, leaf_w: float, leaf_h: float) -> void:
	var metal := ProceduralMaterials.get_material("brushed_metal")
	var glass := ProceduralMaterials.get_material("glass_partition")
	var cyan := ProceduralMaterials.get_material("neon_cyan")
	var mid_x := dir_to_center * (leaf_w * 0.5)

	# Aluminum perimeter frame
	hinge.add_child(_box_mesh(Vector3(leaf_w, 0.18, 0.10), metal, Vector3(mid_x, leaf_h - 0.09, 0.0)))
	hinge.add_child(_box_mesh(Vector3(leaf_w, 0.36, 0.10), metal, Vector3(mid_x, 0.18, 0.0)))
	hinge.add_child(_box_mesh(Vector3(0.14, leaf_h, 0.10), metal, Vector3(dir_to_center * 0.07, leaf_h * 0.5, 0.0)))
	hinge.add_child(_box_mesh(Vector3(0.14, leaf_h, 0.10), metal, Vector3(dir_to_center * (leaf_w - 0.07), leaf_h * 0.5, 0.0)))

	# Translucent glass panel
	var glass_h := leaf_h - 0.54
	hinge.add_child(_box_mesh(Vector3(leaf_w - 0.28, glass_h, 0.04), glass, Vector3(mid_x, 0.36 + glass_h * 0.5, 0.0)))

	# Safety accent stripe across glass + horizontal chrome push bar
	hinge.add_child(_box_mesh(Vector3(leaf_w - 0.32, 0.06, 0.055), cyan, Vector3(mid_x, 1.58, 0.0)))
	hinge.add_child(_box_mesh(Vector3(leaf_w - 0.36, 0.08, 0.22), metal, Vector3(mid_x, 1.05, 0.0)))


func _build_trigger() -> void:
	_trigger_area = Area3D.new()
	_trigger_area.name = "DoorTrigger"
	_trigger_area.collision_layer = 0
	_trigger_area.collision_mask = 1 << 2 # Layer 3: Racers
	_trigger_area.monitoring = true

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(door_width + 1.5, 4.5, 11.5)
	col.shape = box
	col.position = Vector3(0.0, 2.25, 0.0)
	_trigger_area.add_child(col)

	_trigger_area.body_entered.connect(_on_body_entered)
	add_child(_trigger_area)


func _on_body_entered(body: Node3D) -> void:
	if body is ChairController:
		var chair := body as ChairController
		var dir_sign := 1.0 if (-chair.global_transform.basis.z).dot(-global_transform.basis.z) >= 0.0 else -1.0

		# Positive Y rotation swings +X (left leaf) toward -Z (door forward); negative swings -X (right leaf) toward -Z.
		var target_left := dir_sign * deg_to_rad(104.0)
		var target_right := -dir_sign * deg_to_rad(104.0)
		if not _is_open or signf(_open_dir) != dir_sign:
			_tween_doors(target_left, target_right, 0.20, Tween.TRANS_BACK, Tween.EASE_OUT)
		_is_open = true
		_open_dir = dir_sign
		_close_timer = 2.2

		if chair.is_local_player:
			AudioManager.play_sfx("door_swing", 0.65, randf_range(0.94, 1.08))
			var cam := get_viewport().get_camera_3d()
			if cam is RacingCamera:
				(cam as RacingCamera).add_shake(0.10)


func _tween_doors(target_left: float, target_right: float, duration: float, trans: Tween.TransitionType, ease_type: Tween.EaseType) -> void:
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween()
	_door_tween.set_parallel(true)
	_door_tween.set_trans(trans)
	_door_tween.set_ease(ease_type)
	_door_tween.tween_property(_left_hinge, "rotation:y", target_left, duration)
	_door_tween.tween_property(_right_hinge, "rotation:y", target_right, duration)


func _box_mesh(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	return mi
