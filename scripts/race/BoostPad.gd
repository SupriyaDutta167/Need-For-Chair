class_name BoostPad
extends Area3D

## Floor turbo strip that surges any chair driving across it.

@export var pad_size: Vector2 = Vector2(3.6, 5.0)


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 1 << 2
	monitoring = true

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(pad_size.x, 1.2, pad_size.y)
	col.shape = box
	col.position = Vector3(0.0, 0.5, 0.0)
	add_child(col)

	var mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(pad_size.x, 0.04, pad_size.y)
	mesh.mesh = plane
	mesh.material_override = ProceduralMaterials.get_material("neon_cyan")
	mesh.position = Vector3(0.0, 0.025, 0.0)
	add_child(mesh)

	# Glowing chevron bars
	for i in 3:
		var bar := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(pad_size.x * 0.75, 0.06, 0.35)
		bar.mesh = b
		bar.material_override = ProceduralMaterials.get_material("neon_amber")
		bar.position = Vector3(0.0, 0.04, -pad_size.y * 0.28 + float(i) * (pad_size.y * 0.28))
		add_child(bar)

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is ChairController:
		(body as ChairController).apply_boost_pad()
