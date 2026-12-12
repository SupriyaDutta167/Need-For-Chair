class_name MainMenu
extends Control

## Premium Main Menu with live 3D rotating chair showcase, Career/Quick/TimeTrial/Practice selectors,
## and integrated Settings modal (Graphics Presets, Gyroscope Steering, Audio Volumes, FPS toggle).

var _turntable: Node3D
var _chair_visual: ChairVisual
var _credits_label: Label
var _career_label: Label
var _mode_modal: Control
var _mode_title: Label
var _selected_mode: String = "CAREER"
var _selected_track: String = "corporate_office"
var _selected_diff: String = "Normal"
var _track_list_box: VBoxContainer
var _settings_modal: Control
var _showcase_vp: SubViewport
var _showcase_env: WorldEnvironment
var _showcase_light: DirectionalLight3D


func _ready() -> void:
	AudioManager.start_music(false)
	_build_3d_showcase()
	_build_ui()


func _build_3d_showcase() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	svc.add_child(vp)

	var world_env := WorldEnvironment.new()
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
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.6
	world_env.environment = env
	vp.add_child(world_env)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-38.0, -40.0, 0.0)
	key_light.light_color = Color(1.0, 0.88, 0.72)
	key_light.light_energy = 1.4
	key_light.shadow_enabled = true
	vp.add_child(key_light)

	_showcase_vp = vp
	_showcase_env = world_env
	_showcase_light = key_light
	GraphicsManager.apply_to_subviewport(vp, world_env, key_light)
	if not GraphicsManager.preset_changed.is_connected(_on_graphics_preset_changed):
		GraphicsManager.preset_changed.connect(_on_graphics_preset_changed)

	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(2.2, 2.0, -2.5)
	rim_light.light_color = Color(0.18, 0.78, 1.0)
	rim_light.light_energy = 3.2
	rim_light.omni_range = 10.0
	vp.add_child(rim_light)

	var cam := Camera3D.new()
	cam.position = Vector3(-1.05, 1.32, 2.35)
	cam.look_at_from_position(cam.position, Vector3(-0.48, 0.72, 0.0), Vector3.UP)
	vp.add_child(cam)

	# Showroom pedestal
	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.18
	cyl.bottom_radius = 1.28
	cyl.height = 0.16
	ped.mesh = cyl
	ped.material_override = ProceduralMaterials.get_material("dark_metal")
	ped.position = Vector3(0.0, -0.08, 0.0)
	vp.add_child(ped)

	var ring := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 1.24
	rcyl.bottom_radius = 1.30
	rcyl.height = 0.04
	ring.mesh = rcyl
	ring.material_override = ProceduralMaterials.get_material("neon_amber")
	ring.position = Vector3(0.0, -0.095, 0.0)
	vp.add_child(ring)

	OfficeShowcaseBackdrop.build(vp, "right")

	_turntable = Node3D.new()
	vp.add_child(_turntable)

	_chair_visual = ChairVisual.new()
	var cid := ProgressionManager.get_selected_chair()
	var cfg := ProgressionManager.get_chair_config(cid)
	_chair_visual.configure(cid, str(cfg.get("paint", "slate")), str(cfg.get("wheel", "standard_nylon")))
	_turntable.add_child(_chair_visual)


func _on_graphics_preset_changed(_preset_name: String) -> void:
	GraphicsManager.apply_to_subviewport(_showcase_vp, _showcase_env, _showcase_light)


func _process(delta: float) -> void:
	if _turntable != null:
		_turntable.rotation.y += delta * 0.45


func _build_ui() -> void:
	# Left gradient scrim for readability
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	scrim.offset_right = 560
	scrim.color = Color(0.03, 0.04, 0.08, 0.84)
	add_child(scrim)

	var left_col := VBoxContainer.new()
	left_col.position = Vector2(44, 34)
	left_col.custom_minimum_size = Vector2(460, 650)
	left_col.add_theme_constant_override("separation", 12)
	add_child(left_col)

	var brand := Label.new()
	brand.text = "NEED FOR CHAIRS"
	brand.add_theme_font_size_override("font_size", 46)
	brand.add_theme_color_override("font_color", Color(1.0, 0.68, 0.14))
	left_col.add_child(brand)

	var tagline := Label.new()
	tagline.text = "\"YOUR CAREER IS ON THE LINE. YOUR CHAIR IS YOUR RIDE.\""
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD
	tagline.add_theme_font_size_override("font_size", 15)
	tagline.add_theme_color_override("font_color", Color(0.75, 0.84, 0.96))
	left_col.add_child(tagline)

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 18)
	left_col.add_child(status_row)

	_credits_label = Label.new()
	_credits_label.text = "CREDITS: $%d" % ProgressionManager.get_credits()
	_credits_label.add_theme_font_size_override("font_size", 19)
	_credits_label.add_theme_color_override("font_color", Color(0.28, 0.95, 0.56))
	status_row.add_child(_credits_label)

	var stage := ProgressionManager.get_career_stage()
	var completed := bool(SaveManager.get_data().get("career_completed", false))
	_career_label = Label.new()
	if completed:
		_career_label.text = "CEO CHAMPION!"
	else:
		var stage_tid: String = TrackCatalog.TRACK_ORDER[mini(stage, TrackCatalog.TRACK_ORDER.size() - 1)]
		_career_label.text = "CAREER %d/%d — %s" % [mini(stage + 1, TrackCatalog.TRACK_ORDER.size()), TrackCatalog.TRACK_ORDER.size(), TrackCatalog.get_track(stage_tid)["department"]]
	_career_label.add_theme_font_size_override("font_size", 17)
	_career_label.add_theme_color_override("font_color", Color(0.25, 0.86, 1.0))
	status_row.add_child(_career_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	left_col.add_child(spacer)

	# Menu Buttons
	var play_btn := _make_menu_button("PLAY (QUICK CAREER RACE)", Color(0.92, 0.52, 0.08))
	play_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		var st := clampi(ProgressionManager.get_career_stage(), 0, TrackCatalog.TRACK_ORDER.size() - 1)
		var tid: String = TrackCatalog.TRACK_ORDER[st]
		if not bool(TrackCatalog.get_track(tid).get("implemented", false)):
			tid = "corporate_office"
		GameManager.start_race("CAREER", tid, "Normal", 1)
	)
	left_col.add_child(play_btn)

	var career_btn := _make_menu_button("CAREER MODE", Color(0.16, 0.44, 0.72))
	career_btn.pressed.connect(func(): _open_mode_modal("CAREER"))
	left_col.add_child(career_btn)

	var quick_btn := _make_menu_button("QUICK RACE", Color(0.18, 0.24, 0.34))
	quick_btn.pressed.connect(func(): _open_mode_modal("QUICK_RACE"))
	left_col.add_child(quick_btn)

	var tt_btn := _make_menu_button("TIME TRIAL", Color(0.18, 0.24, 0.34))
	tt_btn.pressed.connect(func(): _open_mode_modal("TIME_TRIAL"))
	left_col.add_child(tt_btn)

	var prac_btn := _make_menu_button("PRACTICE", Color(0.18, 0.24, 0.34))
	prac_btn.pressed.connect(func(): _open_mode_modal("PRACTICE"))
	left_col.add_child(prac_btn)

	var garage_btn := _make_menu_button("GARAGE & UPGRADES", Color(0.14, 0.56, 0.42))
	garage_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		GameManager.open_garage()
	)
	left_col.add_child(garage_btn)

	var settings_btn := _make_menu_button("SETTINGS", Color(0.24, 0.26, 0.32))
	settings_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_settings_modal.visible = true
	)
	left_col.add_child(settings_btn)

	# Active Chair Info Badge bottom-right
	var cid := ProgressionManager.get_selected_chair()
	var cinfo := ChairCatalog.get_chair(cid)
	var chair_badge := Label.new()
	chair_badge.text = "ACTIVE RIDE: %s\n%s" % [cinfo.get("display_name", ""), cinfo.get("subtitle", "")]
	chair_badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	chair_badge.offset_left = -430
	chair_badge.offset_right = -32
	chair_badge.offset_top = -84
	chair_badge.offset_bottom = -24
	chair_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	chair_badge.add_theme_font_size_override("font_size", 20)
	chair_badge.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65))
	add_child(chair_badge)

	_build_mode_modal()
	_build_settings_modal()


func _build_mode_modal() -> void:
	_mode_modal = ColorRect.new()
	_mode_modal.color = Color(0.02, 0.03, 0.06, 0.82)
	_mode_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mode_modal.visible = false
	add_child(_mode_modal)

	var card := _make_panel(Color(0.07, 0.09, 0.15, 0.97), Color(0.95, 0.58, 0.14))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -360
	card.offset_right = 360
	card.offset_top = -260
	card.offset_bottom = 260
	_mode_modal.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	_mode_title = Label.new()
	_mode_title.text = "SELECT TRACK"
	_mode_title.add_theme_font_size_override("font_size", 28)
	_mode_title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.16))
	vbox.add_child(_mode_title)

	var track_scroll := ScrollContainer.new()
	track_scroll.custom_minimum_size = Vector2(660, 260)
	track_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(track_scroll)

	_track_list_box = VBoxContainer.new()
	_track_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_track_list_box.add_theme_constant_override("separation", 8)
	track_scroll.add_child(_track_list_box)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 10)
	vbox.add_child(diff_row)

	var dlbl := Label.new()
	dlbl.text = "DIFFICULTY:"
	dlbl.add_theme_font_size_override("font_size", 18)
	diff_row.add_child(dlbl)

	for d in ["Easy", "Normal", "Hard"]:
		var db := _make_small_btn(d, Color(0.20, 0.28, 0.40))
		db.pressed.connect(func():
			_selected_diff = d
			AudioManager.play_sfx("ui_click")
		)
		diff_row.add_child(db)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 12)
	vbox.add_child(actions)

	var cancel := _make_small_btn("BACK", Color(0.42, 0.18, 0.20))
	cancel.pressed.connect(func(): _mode_modal.visible = false)
	actions.add_child(cancel)

	var start_btn := _make_small_btn("START RACE", Color(0.90, 0.52, 0.10))
	start_btn.custom_minimum_size = Vector2(180, 48)
	start_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		GameManager.start_race(_selected_mode, _selected_track, _selected_diff, 0)
	)
	actions.add_child(start_btn)


func _open_mode_modal(mode: String) -> void:
	AudioManager.play_sfx("ui_click")
	_selected_mode = mode
	_mode_title.text = "%s — SELECT TRACK" % mode.replace("_", " ")
	for c in _track_list_box.get_children():
		c.queue_free()

	var career_stage := ProgressionManager.get_career_stage()
	for tid in TrackCatalog.TRACK_ORDER:
		var t: Dictionary = TrackCatalog.get_track(tid)
		var impl := bool(t.get("implemented", false))
		var stage_idx := int(t.get("stage_index", 0))
		var unlocked := impl and (mode != "CAREER" or stage_idx <= career_stage)

		var btn := Button.new()
		var best := ProgressionManager.get_best_time(tid)
		var best_str := RaceManager.format_time(best) if best > 0.0 else "--:--.--"
		var status := "READY" if unlocked else ("COMING SOON (MILESTONE 4)" if not impl else "LOCKED")
		btn.text = "%s  |  %s  |  BEST: %s  [%s]" % [t["name"], t["department"], best_str, status]
		btn.custom_minimum_size = Vector2(640, 46)
		btn.disabled = not unlocked
		btn.pressed.connect(func():
			_selected_track = tid
			AudioManager.play_sfx("ui_click")
		)
		_track_list_box.add_child(btn)

	_mode_modal.visible = true


func _build_settings_modal() -> void:
	_settings_modal = ColorRect.new()
	_settings_modal.color = Color(0.02, 0.03, 0.06, 0.84)
	_settings_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_modal.visible = false
	add_child(_settings_modal)

	var card := _make_panel(Color(0.07, 0.09, 0.15, 0.97), Color(0.22, 0.78, 0.96))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -310
	card.offset_right = 310
	card.offset_top = -240
	card.offset_bottom = 240
	_settings_modal.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "SETTINGS"
	hdr.add_theme_font_size_override("font_size", 28)
	hdr.add_theme_color_override("font_color", Color(0.22, 0.84, 1.0))
	vbox.add_child(hdr)

	# Graphics presets
	var gfx_row := HBoxContainer.new()
	gfx_row.add_theme_constant_override("separation", 8)
	vbox.add_child(gfx_row)
	var gl := Label.new()
	gl.text = "GRAPHICS:"
	gl.custom_minimum_size = Vector2(140, 0)
	gfx_row.add_child(gl)

	for p in GraphicsManager.get_preset_names():
		var pb := _make_small_btn(p, Color(0.20, 0.28, 0.42))
		pb.pressed.connect(func():
			GraphicsManager.apply_preset(p)
			AudioManager.play_sfx("ui_click")
		)
		gfx_row.add_child(pb)

	var settings: Dictionary = SaveManager.get_data().get("settings", {})

	var gyro_chk := CheckButton.new()
	gyro_chk.text = "Gyroscope / Tilt Steering (Android)"
	gyro_chk.button_pressed = bool(settings.get("gyro_steering", false))
	gyro_chk.toggled.connect(func(on: bool):
		var d := SaveManager.get_data()
		d["settings"]["gyro_steering"] = on
		SaveManager.save_data()
	)
	vbox.add_child(gyro_chk)

	var fps_chk := CheckButton.new()
	fps_chk.text = "Show FPS Counter in Race"
	fps_chk.button_pressed = bool(settings.get("show_fps", true))
	fps_chk.toggled.connect(func(on: bool):
		var d := SaveManager.get_data()
		d["settings"]["show_fps"] = on
		SaveManager.save_data()
	)
	vbox.add_child(fps_chk)

	# Volume Sliders
	var master_row := _make_slider_row("Master Volume", AudioManager.master_volume, func(v: float):
		AudioManager.set_volumes(v, AudioManager.music_volume, AudioManager.sfx_volume)
	)
	vbox.add_child(master_row)

	var music_row := _make_slider_row("Music Volume", AudioManager.music_volume, func(v: float):
		AudioManager.set_volumes(AudioManager.master_volume, v, AudioManager.sfx_volume)
	)
	vbox.add_child(music_row)

	var sfx_row := _make_slider_row("SFX Volume", AudioManager.sfx_volume, func(v: float):
		AudioManager.set_volumes(AudioManager.master_volume, AudioManager.music_volume, v)
	)
	vbox.add_child(sfx_row)

	var close_row := HBoxContainer.new()
	close_row.add_theme_constant_override("separation", 12)
	vbox.add_child(close_row)

	var reset_btn := _make_small_btn("RESET SAVE", Color(0.55, 0.16, 0.18))
	reset_btn.pressed.connect(func():
		SaveManager.reset_save()
		AudioManager.play_sfx("ui_click")
		GameManager.open_main_menu()
	)
	close_row.add_child(reset_btn)

	var close_btn := _make_small_btn("CLOSE", Color(0.86, 0.48, 0.12))
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_settings_modal.visible = false
	)
	close_row.add_child(close_btn)


func _make_slider_row(lbl_text: String, initial: float, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = lbl_text
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = initial
	sl.custom_minimum_size = Vector2(320, 28)
	sl.value_changed.connect(on_change)
	row.add_child(sl)
	return row


func _make_menu_button(txt: String, bg: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(390, 52)
	b.add_theme_font_size_override("font_size", 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	b.add_theme_stylebox_override("normal", sb)
	var hv := sb.duplicate()
	hv.bg_color = bg.lightened(0.14)
	b.add_theme_stylebox_override("hover", hv)
	return b


func _make_small_btn(txt: String, bg: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(105, 42)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	b.add_theme_stylebox_override("normal", sb)
	return b


func _make_panel(bg: Color, border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	return p
