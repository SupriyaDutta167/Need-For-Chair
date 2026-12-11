class_name DeployedObstacle
extends Area3D

## World hazard deployed behind a chair (Banana Peel or Printer Jam paper stack).
## Automatically ignores its deployer for 1.2s and despawns after lifetime expires.

var hazard_type: String = "banana_peel"
var owner_id: String = ""
var _age: float = 0.0
var _mesh_root: Node3D


func _ready() -> void:
	collision_layer = 1 << 3 # Layer 4: Obstacles
	collision_mask = 1 << 2  # Layer 3: Racers
	monitoring = true
	monitorable = true

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.72 if hazard_type == "banana_peel" else 1.05
	col.shape = sph
	col.position = Vector3(0.0, 0.35, 0.0)
	add_child(col)

	_mesh_root = Node3D.new()
	add_child(_mesh_root)
	_build_visual()

	body_entered.connect(_on_body_entered)


func _build_visual() -> void:
	if hazard_type == "banana_peel":
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.98, 0.85, 0.12)
		mat.emission_enabled = true
		mat.emission = Color(0.95, 0.78, 0.08)
		mat.emission_energy_multiplier = 0.65
		mat.roughness = 0.32
		for i in 3:
			var petal := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.16, 0.06, 0.42)
			petal.mesh = b
			petal.material_override = mat
			petal.rotation.y = (TAU / 3.0) * float(i)
			petal.rotation.x = 0.25
			petal.position = Vector3(0.0, 0.08, 0.0)
			_mesh_root.add_child(petal)
	else:
		# Printer Jam: Chaotic scattered reams of jammed office paper + red warning beacon
		var paper_mat := StandardMaterial3D.new()
		paper_mat.albedo_color = Color(0.95, 0.96, 0.98)
		paper_mat.roughness = 0.85
		for i in 6:
			var sheet := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.55, 0.06, 0.42)
			sheet.mesh = b
			sheet.material_override = paper_mat
			sheet.position = Vector3(
				sin(float(i) * 1.9) * 0.45,
				0.06 + float(i) * 0.055,
				cos(float(i) * 2.3) * 0.28
			)
			sheet.rotation = Vector3(0.1 * sin(i), float(i) * 0.7, 0.12 * cos(i))
			_mesh_root.add_child(sheet)

		var alert_mat := StandardMaterial3D.new()
		alert_mat.albedo_color = Color(1.0, 0.18, 0.12)
		alert_mat.emission_enabled = true
		alert_mat.emission = Color(1.0, 0.15, 0.10)
		alert_mat.emission_energy_multiplier = 2.4
		var beacon := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.28, 0.28, 0.28)
		beacon.mesh = box
		beacon.material_override = alert_mat
		beacon.position = Vector3(0.0, 0.48, 0.0)
		_mesh_root.add_child(beacon)


func _process(delta: float) -> void:
	_age += delta
	if _age > 18.0:
		queue_free()
		return
	if _mesh_root != null and hazard_type == "banana_peel":
		_mesh_root.rotation.y += delta * 1.4


func _on_body_entered(body: Node3D) -> void:
	if body is ChairController:
		var chair := body as ChairController
		if chair.participant_id == owner_id and _age < 1.2:
			return
		if hazard_type == "banana_peel":
			chair.apply_banana_slip()
		else:
			chair.apply_printer_jam_hit()
		queue_free()
