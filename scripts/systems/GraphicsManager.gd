extends Node

## Manages quality presets (Ultra, High, Medium, Low) and Android performance scaling.
## Uses Godot's Mobile renderer with dynamic resolution scale, MSAA, shadow quality, and environment effects.

signal preset_changed(preset_name: String)

const PRESETS := {
	"Ultra": {
		"render_scale": 1.0,
		"msaa": Viewport.MSAA_4X,
		"shadow_bias": 0.03,
		"shadows_enabled": true,
		"glow_enabled": true,
		"fog_enabled": true,
		"reflections_enabled": true,
		"target_fps": 60,
		"draw_distance": 260.0,
	},
	"High": {
		"render_scale": 0.88,
		"msaa": Viewport.MSAA_2X,
		"shadow_bias": 0.04,
		"shadows_enabled": true,
		"glow_enabled": true,
		"fog_enabled": true,
		"reflections_enabled": true,
		"target_fps": 60,
		"draw_distance": 210.0,
	},
	"Medium": {
		"render_scale": 0.75,
		"msaa": Viewport.MSAA_DISABLED,
		"shadow_bias": 0.05,
		"shadows_enabled": true,
		"glow_enabled": true,
		"fog_enabled": true,
		"reflections_enabled": false,
		"target_fps": 60,
		"draw_distance": 165.0,
	},
	"Low": {
		"render_scale": 0.60,
		"msaa": Viewport.MSAA_DISABLED,
		"shadow_bias": 0.06,
		"shadows_enabled": false,
		"glow_enabled": false,
		"fog_enabled": false,
		"reflections_enabled": false,
		"target_fps": 30,
		"draw_distance": 125.0,
	},
}

var current_preset: String = "High"


func _ready() -> void:
	var settings: Dictionary = SaveManager.get_data().get("settings", {})
	var saved_preset := str(settings.get("graphics_preset", "High"))
	if not PRESETS.has(saved_preset):
		saved_preset = "High"
	# Default Android devices to High (or Medium if low-end) on first launch
	apply_preset(saved_preset, false)


func get_preset_names() -> Array[String]:
	return ["Ultra", "High", "Medium", "Low"]


func get_preset_config(preset_name: String = "") -> Dictionary:
	var key := preset_name if not preset_name.is_empty() else current_preset
	return PRESETS.get(key, PRESETS["High"])


func apply_preset(preset_name: String, save_to_disk: bool = true) -> void:
	if not PRESETS.has(preset_name):
		return
	current_preset = preset_name
	var cfg: Dictionary = PRESETS[preset_name]

	var root_vp := get_viewport()
	if root_vp != null:
		root_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root_vp.scaling_3d_scale = float(cfg["render_scale"])
		root_vp.msaa_3d = int(cfg["msaa"])

	RenderingServer.directional_shadow_atlas_set_size(2048 if (preset_name == "Ultra" or preset_name == "High") else 1024, true)
	Engine.max_fps = int(cfg["target_fps"])

	if save_to_disk:
		var data := SaveManager.get_data()
		var settings: Dictionary = data.get("settings", {})
		settings["graphics_preset"] = preset_name
		data["settings"] = settings
		SaveManager.save_data()

	preset_changed.emit(preset_name)


func apply_to_scene(world_env: WorldEnvironment, dir_light: DirectionalLight3D, camera: Camera3D, probes_root: Node = null) -> void:
	var cfg := get_preset_config()
	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		env.glow_enabled = bool(cfg["glow_enabled"])
		env.fog_enabled = bool(cfg["fog_enabled"])

	if dir_light != null:
		dir_light.shadow_enabled = bool(cfg["shadows_enabled"])
		dir_light.shadow_bias = float(cfg["shadow_bias"])

	if camera != null:
		camera.far = float(cfg["draw_distance"])

	if probes_root != null:
		var refl_on := bool(cfg["reflections_enabled"])
		for child in probes_root.get_children():
			if child is ReflectionProbe:
				child.visible = refl_on


func apply_to_subviewport(vp: SubViewport, world_env: WorldEnvironment, dir_light: DirectionalLight3D) -> void:
	var cfg := get_preset_config()
	if vp != null:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = float(cfg["render_scale"])
		vp.msaa_3d = int(cfg["msaa"])

	if world_env != null and world_env.environment != null:
		world_env.environment.glow_enabled = bool(cfg["glow_enabled"])

	if dir_light != null:
		dir_light.shadow_enabled = bool(cfg["shadows_enabled"])
