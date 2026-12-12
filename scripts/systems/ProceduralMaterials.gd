class_name ProceduralMaterials
extends Object

## Generates and caches lightweight procedural PBR textures and StandardMaterial3D instances.
## Using shared materials keeps Android draw calls, shader compilations, and VRAM usage low.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_material(key: String) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	match key:
		"terrazzo_floor":
			var tex := _make_tile_texture(256, Color(0.11, 0.13, 0.16), Color(0.08, 0.09, 0.12), 4, true)
			mat.albedo_texture = tex
			mat.roughness = 0.24
			mat.metallic = 0.08
			mat.uv1_scale = Vector3(2.5, 2.5, 1.0)
		"carpet_tile":
			var tex := _make_tile_texture(256, Color(0.14, 0.18, 0.24), Color(0.11, 0.14, 0.19), 8, false)
			mat.albedo_texture = tex
			mat.roughness = 0.88
			mat.uv1_scale = Vector3(2.5, 2.5, 1.0)
		"track_asphalt":
			var tex := _make_speckle_texture(256, Color(0.09, 0.10, 0.12), 0.03)
			mat.albedo_texture = tex
			mat.roughness = 0.48
			mat.metallic = 0.05
			mat.uv1_scale = Vector3(2.5, 2.5, 1.0)
		"walnut_wood":
			var tex := _make_wood_texture(256, Color(0.32, 0.19, 0.11), Color(0.22, 0.12, 0.07))
			mat.albedo_texture = tex
			mat.roughness = 0.34
			mat.metallic = 0.04
		"desk_top_light":
			var tex := _make_wood_texture(256, Color(0.68, 0.58, 0.45), Color(0.56, 0.46, 0.35))
			mat.albedo_texture = tex
			mat.roughness = 0.40
		"brushed_metal":
			var tex := _make_brushed_texture(128, Color(0.72, 0.75, 0.80))
			mat.albedo_texture = tex
			mat.metallic = 0.86
			mat.roughness = 0.26
		"dark_metal":
			mat.albedo_color = Color(0.14, 0.15, 0.18)
			mat.metallic = 0.78
			mat.roughness = 0.32
		"gold_metal":
			mat.albedo_color = Color(0.92, 0.72, 0.22)
			mat.metallic = 0.90
			mat.roughness = 0.22
		"cubicle_fabric":
			var tex := _make_speckle_texture(128, Color(0.24, 0.28, 0.34), 0.04)
			mat.albedo_texture = tex
			mat.roughness = 0.92
		"office_wall":
			var tex := _make_speckle_texture(128, Color(0.74, 0.76, 0.78), 0.015)
			mat.albedo_texture = tex
			mat.roughness = 0.65
		"drywall_office":
			var tex := _make_speckle_texture(128, Color(0.66, 0.69, 0.74), 0.015)
			mat.albedo_texture = tex
			mat.roughness = 0.72
		"glass_partition":
			mat.albedo_color = Color(0.55, 0.78, 0.92, 0.26)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.06
			mat.metallic = 0.12
		"hazard_stripe":
			var tex := _make_hazard_texture(128)
			mat.albedo_texture = tex
			mat.roughness = 0.42
		"neon_amber":
			mat.albedo_color = Color(1.0, 0.58, 0.10)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.52, 0.08)
			mat.emission_energy_multiplier = 2.4
			mat.roughness = 0.2
		"neon_cyan":
			mat.albedo_color = Color(0.15, 0.85, 1.0)
			mat.emission_enabled = true
			mat.emission = Color(0.12, 0.82, 1.0)
			mat.emission_energy_multiplier = 2.2
			mat.roughness = 0.2
		"neon_green":
			mat.albedo_color = Color(0.22, 0.95, 0.45)
			mat.emission_enabled = true
			mat.emission = Color(0.18, 0.92, 0.40)
			mat.emission_energy_multiplier = 2.2
			mat.roughness = 0.2
		"monitor_screen":
			mat.albedo_color = Color(0.10, 0.22, 0.38)
			mat.emission_enabled = true
			mat.emission = Color(0.16, 0.46, 0.78)
			mat.emission_energy_multiplier = 1.2
			mat.roughness = 0.12
		"plant_leaf":
			mat.albedo_color = Color(0.14, 0.42, 0.18)
			mat.roughness = 0.55
		"skyline_building":
			var tex := _make_skyline_windows_texture(128)
			mat.albedo_texture = tex
			mat.emission_enabled = true
			mat.emission_texture = tex
			mat.emission_energy_multiplier = 0.9
			mat.roughness = 0.35
		"concrete_garage":
			var tex := _make_speckle_texture(256, Color(0.20, 0.22, 0.24), 0.045)
			mat.albedo_texture = tex
			mat.roughness = 0.78
			mat.uv1_scale = Vector3(2.5, 2.5, 1.0)
		"rooftop_concrete":
			var tex := _make_tile_texture(256, Color(0.26, 0.28, 0.32), Color(0.18, 0.20, 0.24), 4, true)
			mat.albedo_texture = tex
			mat.roughness = 0.72
			mat.uv1_scale = Vector3(2.5, 2.5, 1.0)
		"cafeteria_tile":
			var tex := _make_tile_texture(256, Color(0.84, 0.80, 0.74), Color(0.64, 0.58, 0.52), 8, true)
			mat.albedo_texture = tex
			mat.roughness = 0.28
			mat.metallic = 0.06
			mat.uv1_scale = Vector3(2.5, 2.5, 1.0)
		"executive_marble":
			var tex := _make_wood_texture(256, Color(0.92, 0.90, 0.86), Color(0.72, 0.68, 0.62))
			mat.albedo_texture = tex
			mat.roughness = 0.14
			mat.metallic = 0.10
			mat.uv1_scale = Vector3(2.5, 2.5, 1.0)
		"crimson_carpet":
			var tex := _make_speckle_texture(256, Color(0.36, 0.07, 0.10), 0.03)
			mat.albedo_texture = tex
			mat.roughness = 0.90
			mat.uv1_scale = Vector3(2.5, 2.5, 1.0)
		"acoustic_ceiling":
			var tex := _make_tile_texture(256, Color(0.84, 0.86, 0.88), Color(0.70, 0.73, 0.77), 8, false)
			mat.albedo_texture = tex
			mat.roughness = 0.88
			mat.uv1_scale = Vector3(12.0, 12.0, 1.0)
		"ceiling_troffer":
			mat.albedo_color = Color(0.95, 0.97, 1.0)
			mat.emission_enabled = true
			mat.emission = Color(0.92, 0.95, 1.0)
			mat.emission_energy_multiplier = 1.8
			mat.roughness = 0.20
		"drywall_office":
			var tex := _make_speckle_texture(128, Color(0.68, 0.71, 0.76), 0.015)
			mat.albedo_texture = tex
			mat.roughness = 0.72
		"whiteboard":
			mat.albedo_color = Color(0.94, 0.96, 0.98)
			mat.roughness = 0.16
			mat.metallic = 0.04
		"cardboard_box":
			var tex := _make_speckle_texture(128, Color(0.58, 0.44, 0.28), 0.025)
			mat.albedo_texture = tex
			mat.roughness = 0.85
		"sofa_fabric":
			var tex := _make_speckle_texture(128, Color(0.14, 0.22, 0.36), 0.02)
			mat.albedo_texture = tex
			mat.roughness = 0.90
		_:
			mat.albedo_color = Color(0.5, 0.5, 0.55)
			mat.roughness = 0.6

	_cache[key] = mat
	return mat


static func make_colored_material(color: Color, roughness: float = 0.35, metallic: float = 0.15) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


static func _make_tile_texture(size: int, base: Color, grout: Color, grid_count: int, speckled: bool) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var step := maxi(1, size / grid_count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201
	for y in size:
		for x in size:
			var is_grout := (x % step <= 1) or (y % step <= 1)
			var c := grout if is_grout else base
			if speckled and not is_grout:
				var n := rng.randf_range(-0.025, 0.028)
				c = Color(clampf(c.r + n, 0.0, 1.0), clampf(c.g + n, 0.0, 1.0), clampf(c.b + n, 0.0, 1.0))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_speckle_texture(size: int, base: Color, variance: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	for y in size:
		for x in size:
			var n := rng.randf_range(-variance, variance)
			img.set_pixel(x, y, Color(
				clampf(base.r + n, 0.0, 1.0),
				clampf(base.g + n, 0.0, 1.0),
				clampf(base.b + n, 0.0, 1.0)
			))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_wood_texture(size: int, light_c: Color, dark_c: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var wave := sin(float(y) * 0.25 + sin(float(x) * 0.05) * 2.5) * 0.5 + 0.5
			var streak := sin(float(y) * 0.8 + float(x) * 0.02) * 0.15
			var t := clampf(wave + streak, 0.0, 1.0)
			img.set_pixel(x, y, dark_c.lerp(light_c, t))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_brushed_texture(size: int, base: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for y in size:
		var row_offset := rng.randf_range(-0.04, 0.04)
		for x in size:
			var n := row_offset + rng.randf_range(-0.015, 0.015)
			img.set_pixel(x, y, Color(
				clampf(base.r + n, 0.0, 1.0),
				clampf(base.g + n, 0.0, 1.0),
				clampf(base.b + n, 0.0, 1.0)
			))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_hazard_texture(size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var yellow := Color(0.95, 0.72, 0.08)
	var black := Color(0.08, 0.08, 0.10)
	for y in size:
		for x in size:
			var stripe := ((x + y) / 16) % 2 == 0
			img.set_pixel(x, y, yellow if stripe else black)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_skyline_windows_texture(size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for y in size:
		for x in size:
			var gx := x % 16
			var gy := y % 16
			if gx >= 3 and gx <= 11 and gy >= 3 and gy <= 10:
				var lit := rng.randf() > 0.35
				if lit:
					var warm := rng.randf() > 0.4
					img.set_pixel(x, y, Color(0.95, 0.82, 0.45) if warm else Color(0.55, 0.82, 0.98))
				else:
					img.set_pixel(x, y, Color(0.05, 0.07, 0.10))
			else:
				img.set_pixel(x, y, Color(0.03, 0.04, 0.06))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
