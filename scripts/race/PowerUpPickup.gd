class_name PowerUpPickup
extends Area3D

## Collectible office power-up pad on the track.
## Grants Energy Drink, Coffee, Banana Peel, or Printer Jam and respawns after cooldown.

const TYPES := ["energy_drink", "coffee", "banana_peel", "printer_jam"]

@export var forced_type: String = "" # Leave empty for random cycle
@export var respawn_time: float = 6.0

var _visual_root: Node3D
var _ring_mesh: MeshInstance3D
var _active: bool = true
var _cooldown: float = 0.0
var _time: float = 0.0
var _assigned_type: String = "energy_drink"


func _ready() -> void:
	collision_layer = 1 << 4 # Layer 5: PowerUps
	collision_mask = 1 << 2  # Layer 3: Racers
	monitoring = true

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.05
	col.shape = sph
	col.position = Vector3(0.0, 0.75, 0.0)
	add_child(col)

	_assigned_type = forced_type if not forced_type.is_empty() else TYPES[randi() % TYPES.size()]
	_build_visual()
	body_entered.connect(_on_body_entered)


func _build_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.position = Vector3(0.0, 0.78, 0.0)
	add_child(_visual_root)

	var core_color := _get_type_color(_assigned_type)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = core_color
	mat.emission_enabled = true
	mat.emission = core_color
	mat.emission_energy_multiplier = 2.0
	mat.roughness = 0.18
	mat.metallic = 0.35

	var cube := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.58, 0.58, 0.58)
	cube.mesh = box
	cube.material_override = mat
	cube.rotation = Vector3(0.45, 0.45, 0.25)
	_visual_root.add_child(cube)

	# Glowing base ring on floor
	_ring_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.85
	cyl.bottom_radius = 0.92
	cyl.height = 0.05
	cyl.radial_segments = 16
	_ring_mesh.mesh = cyl
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = core_color
	ring_mat.emission_enabled = true
	ring_mat.emission = core_color
	ring_mat.emission_energy_multiplier = 1.4
	_ring_mesh.material_override = ring_mat
	_ring_mesh.position = Vector3(0.0, 0.03, 0.0)
	add_child(_ring_mesh)


func _get_type_color(t: String) -> Color:
	match t:
		"energy_drink":
			return Color(0.15, 0.92, 1.0)
		"coffee":
			return Color(0.95, 0.58, 0.14)
		"banana_peel":
			return Color(0.98, 0.86, 0.12)
		"printer_jam":
			return Color(0.96, 0.24, 0.28)
		_:
			return Color(0.25, 0.95, 0.55)


func _process(delta: float) -> void:
	_time += delta
	if not _active:
		_cooldown -= delta
		if _cooldown <= 0.0:
			_active = true
			monitoring = true
			if forced_type.is_empty():
				_assigned_type = TYPES[randi() % TYPES.size()]
			_visual_root.visible = true
	else:
		_visual_root.rotation.y += delta * 2.1
		_visual_root.position.y = 0.78 + sin(_time * 3.2) * 0.16


func _on_body_entered(body: Node3D) -> void:
	if not _active:
		return
	if body is ChairController:
		var chair := body as ChairController
		var granted: String = _assigned_type if not forced_type.is_empty() else str(TYPES[randi() % TYPES.size()])
		chair.give_powerup(granted)
		_active = false
		_cooldown = respawn_time
		_visual_root.visible = false
		set_deferred("monitoring", false)
