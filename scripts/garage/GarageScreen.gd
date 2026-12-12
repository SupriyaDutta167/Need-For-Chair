class_name GarageScreen
extends Control

## Interactive 3D Chair Garage & Upgrade Showroom.
## Supports unlocking chairs, equipping, changing paint colors, upgrading wheels, and tuning Engine/Handling/Boost.

var _viewed_chair: String = "intern_chair"
var _turntable: Node3D
var _chair_visual: ChairVisual

var _credits_label: Label
var _chair_title: Label
var _chair_desc: Label
var _stats_label: Label
var _equip_btn: Button
var _upgrade_box: VBoxContainer


func _ready() -> void:
	_viewed_chair = ProgressionManager.get_selected_chair()
	AudioManager.start_music(false)
	_build_3d_stage()
	_build_ui()
	_refresh_view()


func _build_3d_stage() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	svc.add_child(vp)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.14, 0.28)
	sky_mat.sky_horizon_color = Color(0.22, 0.30, 0.46)
	sky_mat.ground_bottom_color = Color(0.04, 0.06, 0.12)
	sky_mat.ground_horizon_color = Color(0.14, 0.20, 0.32)
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.78
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.55
	we.environment = env
	vp.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, -35.0, 0.0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	vp.add_child(sun)

	GraphicsManager.apply_to_subviewport(vp, we, sun)

	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-2.1, 2.0, -2.5)
	rim_light.light_color = Color(0.18, 0.78, 1.0)
	rim_light.light_energy = 2.8
	rim_light.omni_range = 10.0
	vp.add_child(rim_light)

	var cam := Camera3D.new()
	cam.position = Vector3(1.15, 1.35, 2.75)
	cam.look_at_from_position(cam.position, Vector3(0.45, 0.65, 0.0), Vector3.UP)
	vp.add_child(cam)

	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.15
	cyl.bottom_radius = 1.25
	cyl.height = 0.14
	ped.mesh = cyl
	ped.material_override = ProceduralMaterials.get_material("dark_metal")
	ped.position = Vector3(0.0, -0.07, 0.0)
	vp.add_child(ped)

	var ring := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 1.21
	rcyl.bottom_radius = 1.27
	rcyl.height = 0.04
	ring.mesh = rcyl
	ring.material_override = ProceduralMaterials.get_material("neon_cyan")
	ring.position = Vector3(0.0, -0.095, 0.0)
	vp.add_child(ring)

	OfficeShowcaseBackdrop.build(vp, "left")

	_turntable = Node3D.new()
	vp.add_child(_turntable)

	_chair_visual = ChairVisual.new()
	_turntable.add_child(_chair_visual)


func _process(delta: float) -> void:
	if _turntable != null:
		_turntable.rotation.y += delta * 0.55


func _build_ui() -> void:
	# Top Bar
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 28
	top.offset_top = 18
	top.offset_right = -28
	top.offset_bottom = 68
	top.add_theme_constant_override("separation", 20)
	add_child(top)

	var back := Button.new()
	back.text = "< BACK TO MENU"
	back.custom_minimum_size = Vector2(180, 46)
	back.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		GameManager.open_main_menu()
	)
	top.add_child(back)

	var ttl := Label.new()
	ttl.text = "OFFICE GARAGE & TUNING BAY"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", 28)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.70, 0.16))
	top.add_child(ttl)

	_credits_label = Label.new()
	_credits_label.add_theme_font_size_override("font_size", 24)
	_credits_label.add_theme_color_override("font_color", Color(0.28, 0.95, 0.56))
	top.add_child(_credits_label)

	# Right Customization Panel
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -560
	panel.offset_top = 84
	panel.offset_right = -24
	panel.offset_bottom = -24
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.14, 0.90)
	sb.border_color = Color(0.95, 0.58, 0.14, 0.85)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var scroll := ScrollContainer.new()
	panel.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(485, 0)
	vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox)

	# Chair Tier Tabs
	var tier_row := HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 6)
	vbox.add_child(tier_row)
	for cid in ChairCatalog.CHAIR_ORDER:
		var info := ChairCatalog.get_chair(cid)
		var b := Button.new()
		b.text = info["display_name"].replace(" CHAIR", "").replace(" THRONE", "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(func():
			_viewed_chair = cid
			AudioManager.play_sfx("ui_click")
			_refresh_view()
		)
		tier_row.add_child(b)

	_chair_title = Label.new()
	_chair_title.add_theme_font_size_override("font_size", 24)
	_chair_title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.18))
	vbox.add_child(_chair_title)

	_chair_desc = Label.new()
	_chair_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_chair_desc.add_theme_font_size_override("font_size", 14)
	_chair_desc.add_theme_color_override("font_color", Color(0.80, 0.85, 0.92))
	vbox.add_child(_chair_desc)

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 16)
	_stats_label.add_theme_color_override("font_color", Color(0.32, 0.88, 1.0))
	vbox.add_child(_stats_label)

	_equip_btn = Button.new()
	_equip_btn.custom_minimum_size = Vector2(460, 46)
	_equip_btn.pressed.connect(_on_equip_or_unlock_pressed)
	vbox.add_child(_equip_btn)

	# Paint Swatches
	var paint_lbl := Label.new()
	paint_lbl.text = "CHAIR FINISH:"
	paint_lbl.add_theme_font_size_override("font_size", 16)
	vbox.add_child(paint_lbl)

	var paint_row := HBoxContainer.new()
	paint_row.add_theme_constant_override("separation", 6)
	vbox.add_child(paint_row)
	for entry in ChairCatalog.paint_palette:
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(52, 34)
		var psb := StyleBoxFlat.new()
		psb.bg_color = entry["color"]
		psb.corner_radius_top_left = 6
		psb.corner_radius_top_right = 6
		psb.corner_radius_bottom_left = 6
		psb.corner_radius_bottom_right = 6
		sw.add_theme_stylebox_override("normal", psb)
		var pid: String = entry["id"]
		sw.pressed.connect(func():
			ProgressionManager.set_chair_paint(_viewed_chair, pid)
			AudioManager.play_sfx("ui_click")
			_refresh_view()
		)
		paint_row.add_child(sw)

	# Wheel Upgrades & Performance Upgrades
	_upgrade_box = VBoxContainer.new()
	_upgrade_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_upgrade_box)


func _refresh_view() -> void:
	_credits_label.text = "CREDITS: $%d" % ProgressionManager.get_credits()

	var info := ChairCatalog.get_chair(_viewed_chair)
	var cfg := ProgressionManager.get_chair_config(_viewed_chair)
	var paint_id := str(cfg.get("paint", "slate"))
	var wheel_id := str(cfg.get("wheel", "standard_nylon"))
	var upgrades: Dictionary = cfg.get("upgrades", {})

	_chair_visual.configure(_viewed_chair, paint_id, wheel_id)
	_chair_title.text = "%s — %s" % [info["display_name"], info["subtitle"]]
	_chair_desc.text = str(info["description"])

	var stats := ChairCatalog.compute_effective_stats(_viewed_chair, upgrades, wheel_id)
	_stats_label.text = "TOP SPEED: %.1f m/s  |  ACCEL: %.1f  |  HANDLING: %.2f  |  DRIFT: %.2f  |  NITRO: %.0f" % [
		stats["max_speed"], stats["acceleration"], stats["handling"], stats["drift_factor"], stats["boost_capacity"]
	]

	var unlocked := ProgressionManager.is_chair_unlocked(_viewed_chair)
	var is_equipped := ProgressionManager.get_selected_chair() == _viewed_chair
	if not unlocked:
		_equip_btn.text = "UNLOCK FOR $%d" % int(info["cost"])
		_equip_btn.disabled = ProgressionManager.get_credits() < int(info["cost"])
	elif is_equipped:
		_equip_btn.text = "EQUIPPED"
		_equip_btn.disabled = true
	else:
		_equip_btn.text = "EQUIP CHAIR"
		_equip_btn.disabled = false

	for c in _upgrade_box.get_children():
		c.queue_free()

	var upg_hdr := Label.new()
	upg_hdr.text = "PERFORMANCE UPGRADES:"
	upg_hdr.add_theme_font_size_override("font_size", 16)
	_upgrade_box.add_child(upg_hdr)

	for sk in ["engine", "handling", "boost"]:
		var lvl := int(upgrades.get(sk, 0))
		var cost := ProgressionManager.get_upgrade_cost(lvl)
		var b := Button.new()
		b.custom_minimum_size = Vector2(460, 40)
		if lvl >= ProgressionManager.MAX_UPGRADE_LEVEL:
			b.text = "%s  [LVL %d/5 — MAXED]" % [sk.to_upper(), lvl]
			b.disabled = true
		else:
			b.text = "UPGRADE %s  [LVL %d/5] — $%d" % [sk.to_upper(), lvl, cost]
			b.disabled = (not unlocked) or (ProgressionManager.get_credits() < cost)
		b.pressed.connect(func():
			if ProgressionManager.upgrade_chair_stat(_viewed_chair, sk):
				AudioManager.play_sfx("powerup", 0.7, 1.2)
				_refresh_view()
		)
		_upgrade_box.add_child(b)

	var wh_hdr := Label.new()
	wh_hdr.text = "CASTER WHEELS:"
	wh_hdr.add_theme_font_size_override("font_size", 16)
	_upgrade_box.add_child(wh_hdr)

	for wid_v in ChairCatalog.wheel_types.keys():
		var wid := str(wid_v)
		var w := ChairCatalog.get_wheel(wid)
		var w_unlocked := ProgressionManager.is_wheel_unlocked(wid)
		var equipped: bool = (wheel_id == wid)
		var wb := Button.new()
		wb.custom_minimum_size = Vector2(460, 38)
		if equipped:
			wb.text = "%s  [EQUIPPED]" % w["name"]
			wb.disabled = true
		elif w_unlocked:
			wb.text = "EQUIP %s" % w["name"]
		else:
			wb.text = "BUY %s — $%d" % [w["name"], int(w["cost"])]
			wb.disabled = ProgressionManager.get_credits() < int(w["cost"])
		wb.pressed.connect(func():
			if ProgressionManager.purchase_or_equip_wheel(_viewed_chair, wid):
				AudioManager.play_sfx("powerup", 0.65, 1.1)
				_refresh_view()
		)
		_upgrade_box.add_child(wb)


func _on_equip_or_unlock_pressed() -> void:
	if not ProgressionManager.is_chair_unlocked(_viewed_chair):
		if ProgressionManager.unlock_chair(_viewed_chair):
			AudioManager.play_sfx("finish_fanfare", 0.7, 1.1)
	else:
		ProgressionManager.select_chair(_viewed_chair)
		AudioManager.play_sfx("ui_click")
	_refresh_view()
