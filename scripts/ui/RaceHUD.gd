class_name RaceHUD
extends CanvasLayer

## Premium Arcade Racing HUD + Multi-touch Mobile Controls + Minimap + Pause & Results Screens.

var _race_manager: RaceManager
var _track: TrackCourse

var _pos_label: Label
var _lap_label: Label
var _time_label: Label
var _fps_label: Label
var _speed_label: Label
var _boost_bar: ProgressBar
var _drift_badge: Label
var _center_banner: Label
var _wrong_way_label: Label
var _powerup_toast: Label
var _intro_panel: PanelContainer
var _intro_title: Label
var _intro_sub: Label

var _touch_root: Control
var _steer_container: Control
var _gyro_badge: Label
var _left_btn: Button
var _right_btn: Button
var _gas_btn: Button
var _brk_btn: Button
var _drift_btn: Button
var _boost_btn: Button
var _jump_btn: Button
var _powerup_btn: Button
var _left_held: bool = false
var _right_held: bool = false
var _finger_actions: Dictionary = {}
var _using_screen_touch: bool = false
var _gyro_enabled: bool = false
var _last_gyro_sensor_state: int = -1
var _pause_overlay: Control
var _results_overlay: Control
var _results_list_box: VBoxContainer
var _results_header: Label
var _results_reward: Label

var _minimap: MinimapControl
var _speed_lines: SpeedLinesOverlay
var _toast_timer: float = 0.0
var _countdown_hide_timer: float = 0.0


class SpeedLinesOverlay extends Control:
	var intensity: float = 0.0
	var collision_flash: float = 0.0
	var _phase: float = 0.0

	func _process(delta: float) -> void:
		_phase += delta * 18.0
		collision_flash = maxf(0.0, collision_flash - delta * 3.2)
		if intensity > 0.02 or collision_flash > 0.02:
			queue_redraw()

	func _draw() -> void:
		if collision_flash > 0.02:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.14, 0.10, collision_flash * 0.28), true)
		if intensity <= 0.02:
			return
		var center := size * 0.5
		var max_r := center.length()
		var line_count := 28
		for i in line_count:
			var ang := (TAU / float(line_count)) * float(i) + sin(_phase + float(i)) * 0.03
			var dir := Vector2(cos(ang), sin(ang))
			var inner := center + dir * (max_r * lerpf(0.68, 0.44, intensity) + fmod(_phase * 14.0 + float(i) * 37.0, 48.0))
			var outer := center + dir * (max_r * 1.04)
			var col := Color(0.55, 0.90, 1.0, intensity * 0.36)
			draw_line(inner, outer, col, 2.2)


class MinimapControl extends Control:
	var waypoints_2d: PackedVector2Array = PackedVector2Array()
	var bounds_min: Vector2 = Vector2.ZERO
	var bounds_size: Vector2 = Vector2.ONE
	var racers: Array[ChairController] = []

	func set_track(t: TrackCourse) -> void:
		if t == null or t.waypoints.is_empty():
			return
		var min_v := Vector2(INF, INF)
		var max_v := Vector2(-INF, -INF)
		var pts := PackedVector2Array()
		for w in t.waypoints:
			var p := Vector2(w.x, w.z)
			pts.append(p)
			min_v.x = minf(min_v.x, p.x)
			min_v.y = minf(min_v.y, p.y)
			max_v.x = maxf(max_v.x, p.x)
			max_v.y = maxf(max_v.y, p.y)
		waypoints_2d = pts
		bounds_min = min_v
		bounds_size = Vector2(maxf(1.0, max_v.x - min_v.x), maxf(1.0, max_v.y - min_v.y))
		queue_redraw()

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _to_map(world_xz: Vector2) -> Vector2:
		var pad := 14.0
		var usable := size - Vector2(pad * 2.0, pad * 2.0)
		var scale_f := minf(usable.x / bounds_size.x, usable.y / bounds_size.y)
		var centered_offset := (size - bounds_size * scale_f) * 0.5
		return centered_offset + (world_xz - bounds_min) * scale_f

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.11, 0.72), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.58, 0.14, 0.55), false, 2.0)
		if waypoints_2d.size() < 2:
			return
		var mapped := PackedVector2Array()
		for p in waypoints_2d:
			mapped.append(_to_map(p))
		mapped.append(mapped[0])
		draw_polyline(mapped, Color(0.45, 0.58, 0.75, 0.85), 4.0, true)

		for r in racers:
			if r == null or not is_instance_valid(r):
				continue
			var mp := _to_map(Vector2(r.global_position.x, r.global_position.z))
			if r.is_local_player:
				draw_circle(mp, 5.5, Color(1.0, 0.65, 0.10))
				draw_circle(mp, 2.5, Color.WHITE)
			else:
				draw_circle(mp, 4.0, Color(0.25, 0.82, 1.0))


func setup(rm: RaceManager, t: TrackCourse) -> void:
	_race_manager = rm
	_track = t
	_build_ui()
	_connect_signals()
	_refresh_control_visibility()


func _build_ui() -> void:
	# Root HUD container
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_speed_lines = SpeedLinesOverlay.new()
	_speed_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_speed_lines)

	# Top-Left Telemetry Card
	var tl_panel := _make_card(Color(0.05, 0.07, 0.12, 0.78), Color(0.95, 0.58, 0.14, 0.8))
	tl_panel.position = Vector2(22, 18)
	tl_panel.custom_minimum_size = Vector2(275, 118)
	root.add_child(tl_panel)

	var tl_vbox := VBoxContainer.new()
	tl_vbox.add_theme_constant_override("separation", 4)
	tl_panel.add_child(tl_vbox)

	var top_row := HBoxContainer.new()
	tl_vbox.add_child(top_row)

	_pos_label = Label.new()
	_pos_label.text = "1ST / 4"
	_pos_label.add_theme_font_size_override("font_size", 32)
	_pos_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.16))
	_pos_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_pos_label)

	_lap_label = Label.new()
	_lap_label.text = "LAP 1/%d" % _race_manager.total_laps
	_lap_label.add_theme_font_size_override("font_size", 22)
	_lap_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	top_row.add_child(_lap_label)

	_time_label = Label.new()
	_time_label.text = "TIME  00:00.00"
	_time_label.add_theme_font_size_override("font_size", 20)
	_time_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.96))
	tl_vbox.add_child(_time_label)

	# Top-Right Minimap + Pause + FPS
	var tr_box := HBoxContainer.new()
	tr_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_box.offset_left = -280
	tr_box.offset_top = 18
	tr_box.offset_right = -20
	tr_box.offset_bottom = 178
	tr_box.add_theme_constant_override("separation", 12)
	root.add_child(tr_box)

	_minimap = MinimapControl.new()
	_minimap.custom_minimum_size = Vector2(150, 140)
	_minimap.set_track(_track)
	for st in _race_manager.racer_states:
		_minimap.racers.append(st.chair)
	tr_box.add_child(_minimap)

	var tr_btns := VBoxContainer.new()
	tr_btns.add_theme_constant_override("separation", 8)
	tr_box.add_child(tr_btns)

	var pause_btn := _make_action_button("PAUSE", Color(0.16, 0.20, 0.28, 0.88), Vector2(96, 48))
	pause_btn.pressed.connect(_toggle_pause)
	tr_btns.add_child(pause_btn)

	_fps_label = Label.new()
	_fps_label.text = "60 FPS"
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_label.add_theme_font_size_override("font_size", 15)
	_fps_label.add_theme_color_override("font_color", Color(0.45, 0.95, 0.55))
	tr_btns.add_child(_fps_label)

	# Bottom-Center Speedometer + Boost Meter
	var bc_panel := _make_card(Color(0.05, 0.07, 0.12, 0.82), Color(0.18, 0.78, 0.96, 0.75))
	bc_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bc_panel.offset_left = -195
	bc_panel.offset_right = 195
	bc_panel.offset_top = -126
	bc_panel.offset_bottom = -18
	root.add_child(bc_panel)

	var bc_vbox := VBoxContainer.new()
	bc_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bc_panel.add_child(bc_vbox)

	var spd_row := HBoxContainer.new()
	spd_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bc_vbox.add_child(spd_row)

	_speed_label = Label.new()
	_speed_label.text = "000 KM/H"
	_speed_label.add_theme_font_size_override("font_size", 36)
	_speed_label.add_theme_color_override("font_color", Color.WHITE)
	spd_row.add_child(_speed_label)

	_drift_badge = Label.new()
	_drift_badge.text = "  DRIFT!"
	_drift_badge.add_theme_font_size_override("font_size", 20)
	_drift_badge.add_theme_color_override("font_color", Color(1.0, 0.65, 0.12))
	_drift_badge.visible = false
	spd_row.add_child(_drift_badge)

	_boost_bar = ProgressBar.new()
	_boost_bar.min_value = 0.0
	_boost_bar.max_value = 100.0
	_boost_bar.value = 100.0
	_boost_bar.show_percentage = false
	_boost_bar.custom_minimum_size = Vector2(220, 18)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.15, 0.82, 1.0)
	fill_sb.corner_radius_top_left = 4
	fill_sb.corner_radius_top_right = 4
	fill_sb.corner_radius_bottom_left = 4
	fill_sb.corner_radius_bottom_right = 4
	_boost_bar.add_theme_stylebox_override("fill", fill_sb)
	bc_vbox.add_child(_boost_bar)

	# Center Countdown / Wrong Way / Power-Up Toast
	_center_banner = Label.new()
	_center_banner.set_anchors_preset(Control.PRESET_CENTER)
	_center_banner.offset_left = -240
	_center_banner.offset_right = 240
	_center_banner.offset_top = -90
	_center_banner.offset_bottom = 30
	_center_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center_banner.add_theme_font_size_override("font_size", 86)
	_center_banner.add_theme_color_override("font_color", Color(1.0, 0.72, 0.14))
	_center_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_center_banner.add_theme_constant_override("outline_size", 8)
	_center_banner.visible = false
	root.add_child(_center_banner)

	_wrong_way_label = Label.new()
	_wrong_way_label.text = "WRONG WAY!"
	_wrong_way_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wrong_way_label.offset_left = -180
	_wrong_way_label.offset_right = 180
	_wrong_way_label.offset_top = 110
	_wrong_way_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wrong_way_label.add_theme_font_size_override("font_size", 36)
	_wrong_way_label.add_theme_color_override("font_color", Color(1.0, 0.22, 0.20))
	_wrong_way_label.visible = false
	root.add_child(_wrong_way_label)

	_powerup_toast = Label.new()
	_powerup_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_powerup_toast.offset_left = -220
	_powerup_toast.offset_right = 220
	_powerup_toast.offset_top = 64
	_powerup_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_powerup_toast.add_theme_font_size_override("font_size", 24)
	_powerup_toast.add_theme_color_override("font_color", Color(0.25, 0.95, 1.0))
	_powerup_toast.visible = false
	root.add_child(_powerup_toast)

	# Intro Banner
	_intro_panel = _make_card(Color(0.05, 0.07, 0.12, 0.85), Color(1.0, 0.62, 0.14, 0.95))
	_intro_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_intro_panel.offset_left = 120
	_intro_panel.offset_right = -120
	_intro_panel.offset_top = -170
	_intro_panel.offset_bottom = -42
	root.add_child(_intro_panel)

	var ivbox := VBoxContainer.new()
	_intro_panel.add_child(ivbox)
	var track_info := TrackCatalog.get_track(_race_manager.track_id)
	_intro_title = Label.new()
	_intro_title.text = "%s — %s" % [track_info.get("name", "RACE"), track_info.get("department", "")]
	_intro_title.add_theme_font_size_override("font_size", 30)
	_intro_title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.18))
	ivbox.add_child(_intro_title)

	_intro_sub = Label.new()
	_intro_sub.text = "RIVAL: %s  |  TAP TO SKIP" % track_info.get("boss_name", "Ops Lead")
	_intro_sub.add_theme_font_size_override("font_size", 18)
	_intro_sub.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
	ivbox.add_child(_intro_sub)

	_intro_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton or ev is InputEventScreenTouch:
			if ev.is_pressed():
				_race_manager.skip_intro()
	)

	_build_touch_controls(root)
	_build_pause_overlay(root)
	_build_results_overlay(root)


func _build_touch_controls(root: Control) -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_touch_root)

	# Left Side Steering
	_steer_container = Control.new()
	_steer_container.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_steer_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_steer_container.offset_left = 24
	_steer_container.offset_top = -175
	_steer_container.offset_right = 330
	_steer_container.offset_bottom = -20
	_touch_root.add_child(_steer_container)

	_left_btn = _make_hold_button("<", Color(0.14, 0.18, 0.26, 0.78), Vector2(132, 128))
	_left_btn.position = Vector2(0, 14)
	_left_btn.button_down.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		_left_held = true
		_update_touch_steer()
	)
	_left_btn.button_up.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		_left_held = false
		_update_touch_steer()
	)
	_steer_container.add_child(_left_btn)

	_right_btn = _make_hold_button(">", Color(0.14, 0.18, 0.26, 0.78), Vector2(132, 128))
	_right_btn.position = Vector2(150, 14)
	_right_btn.button_down.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		_right_held = true
		_update_touch_steer()
	)
	_right_btn.button_up.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		_right_held = false
		_update_touch_steer()
	)
	_steer_container.add_child(_right_btn)

	_gyro_badge = Label.new()
	_gyro_badge.text = "GYRO STEERING ACTIVE"
	_gyro_badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_gyro_badge.offset_left = 28
	_gyro_badge.offset_top = -54
	_gyro_badge.add_theme_font_size_override("font_size", 16)
	_gyro_badge.add_theme_color_override("font_color", Color(0.25, 0.90, 1.0))
	_gyro_badge.visible = false
	_touch_root.add_child(_gyro_badge)

	# Right Side Pedals & Actions
	var right_panel := Control.new()
	right_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.offset_left = -380
	right_panel.offset_top = -240
	right_panel.offset_right = -20
	right_panel.offset_bottom = -16
	_touch_root.add_child(right_panel)

	_gas_btn = _make_hold_button("GAS", Color(0.12, 0.62, 0.34, 0.84), Vector2(118, 134))
	_gas_btn.position = Vector2(236, 86)
	_gas_btn.button_down.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.touch_throttle = 1.0
	)
	_gas_btn.button_up.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.touch_throttle = 0.0
	)
	right_panel.add_child(_gas_btn)

	_brk_btn = _make_hold_button("BRK", Color(0.68, 0.16, 0.20, 0.84), Vector2(104, 102))
	_brk_btn.position = Vector2(118, 118)
	_brk_btn.button_down.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.touch_brake = 1.0
	)
	_brk_btn.button_up.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.touch_brake = 0.0
	)
	right_panel.add_child(_brk_btn)

	_drift_btn = _make_hold_button("DRIFT", Color(0.86, 0.48, 0.10, 0.84), Vector2(104, 82))
	_drift_btn.position = Vector2(0, 138)
	_drift_btn.button_down.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.touch_drift = true
	)
	_drift_btn.button_up.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.touch_drift = false
	)
	right_panel.add_child(_drift_btn)

	_boost_btn = _make_hold_button("NITRO", Color(0.12, 0.62, 0.88, 0.88), Vector2(118, 72))
	_boost_btn.position = Vector2(236, 0)
	_boost_btn.button_down.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.touch_boost = true
	)
	_boost_btn.button_up.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.touch_boost = false
	)
	right_panel.add_child(_boost_btn)

	_jump_btn = _make_action_button("JUMP", Color(0.45, 0.30, 0.78, 0.84), Vector2(104, 72))
	_jump_btn.position = Vector2(118, 32)
	_jump_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_jump_btn.button_down.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.queue_touch_jump()
	)
	right_panel.add_child(_jump_btn)

	_powerup_btn = _make_action_button("NO ITEM", Color(0.22, 0.26, 0.34, 0.82), Vector2(104, 72))
	_powerup_btn.position = Vector2(0, 52)
	_powerup_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_powerup_btn.disabled = true
	_powerup_btn.button_down.connect(func():
		if _using_screen_touch or not _finger_actions.is_empty(): return
		if _race_manager.player_input: _race_manager.player_input.queue_touch_powerup()
	)
	right_panel.add_child(_powerup_btn)


func _build_pause_overlay(root: Control) -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.color = Color(0.02, 0.03, 0.06, 0.78)
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_overlay.visible = false
	root.add_child(_pause_overlay)

	var panel := _make_card(Color(0.08, 0.10, 0.16, 0.96), Color(0.95, 0.58, 0.14, 0.9))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -210
	panel.offset_right = 210
	panel.offset_top = -200
	panel.offset_bottom = 200
	_pause_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "RACE PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.70, 0.16))
	vbox.add_child(title)

	var resume_btn := _make_action_button("RESUME RACE", Color(0.14, 0.62, 0.34), Vector2(320, 48))
	resume_btn.pressed.connect(_toggle_pause)
	vbox.add_child(resume_btn)

	var restart_btn := _make_action_button("RESTART RACE", Color(0.86, 0.48, 0.10), Vector2(320, 48))
	restart_btn.pressed.connect(func():
		get_tree().paused = false
		GameManager.start_race(
			_race_manager.race_mode,
			_race_manager.track_id,
			_race_manager.difficulty,
			GameManager.custom_lap_count
		)
	)
	vbox.add_child(restart_btn)

	var gfx_btn := _make_action_button("GRAPHICS: %s" % GraphicsManager.current_preset.to_upper(), Color(0.20, 0.34, 0.52), Vector2(320, 46))
	gfx_btn.pressed.connect(func():
		var presets := GraphicsManager.get_preset_names()
		var next_idx := (presets.find(GraphicsManager.current_preset) + 1) % presets.size()
		GraphicsManager.apply_preset(presets[next_idx])
		GraphicsManager.apply_to_scene(_track.world_env, _track.dir_light, _race_manager.camera, _track.probes_root)
		gfx_btn.text = "GRAPHICS: %s" % GraphicsManager.current_preset.to_upper()
	)
	vbox.add_child(gfx_btn)

	var menu_btn := _make_action_button("EXIT TO MAIN MENU", Color(0.58, 0.16, 0.18), Vector2(320, 48))
	menu_btn.pressed.connect(func(): GameManager.open_main_menu())
	vbox.add_child(menu_btn)


func _build_results_overlay(root: Control) -> void:
	_results_overlay = ColorRect.new()
	_results_overlay.color = Color(0.02, 0.03, 0.06, 0.84)
	_results_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_overlay.visible = false
	root.add_child(_results_overlay)

	var panel := _make_card(Color(0.07, 0.09, 0.15, 0.96), Color(1.0, 0.65, 0.16, 0.95))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -230
	panel.offset_bottom = 230
	_results_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_results_header = Label.new()
	_results_header.text = "FINISH!"
	_results_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_header.add_theme_font_size_override("font_size", 34)
	_results_header.add_theme_color_override("font_color", Color(1.0, 0.72, 0.16))
	vbox.add_child(_results_header)

	_results_reward = Label.new()
	_results_reward.text = "+0 CREDITS"
	_results_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_reward.add_theme_font_size_override("font_size", 22)
	_results_reward.add_theme_color_override("font_color", Color(0.28, 0.95, 0.56))
	vbox.add_child(_results_reward)

	_results_list_box = VBoxContainer.new()
	_results_list_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_results_list_box)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var retry_btn := _make_action_button("RACE AGAIN", Color(0.86, 0.48, 0.10), Vector2(180, 48))
	retry_btn.pressed.connect(func():
		GameManager.start_race(_race_manager.race_mode, _race_manager.track_id, _race_manager.difficulty, GameManager.custom_lap_count)
	)
	btn_row.add_child(retry_btn)

	var garage_btn := _make_action_button("GARAGE", Color(0.16, 0.52, 0.78), Vector2(160, 48))
	garage_btn.pressed.connect(func(): GameManager.open_garage())
	btn_row.add_child(garage_btn)

	var menu_btn := _make_action_button("MAIN MENU", Color(0.24, 0.28, 0.36), Vector2(160, 48))
	menu_btn.pressed.connect(func(): GameManager.open_main_menu())
	btn_row.add_child(menu_btn)


func _connect_signals() -> void:
	_race_manager.phase_changed.connect(_on_phase_changed)
	_race_manager.countdown_tick.connect(_on_countdown_tick)
	_race_manager.standings_updated.connect(_on_standings_updated)
	_race_manager.player_lap_updated.connect(_on_player_lap_updated)
	_race_manager.wrong_way_changed.connect(_on_wrong_way_changed)
	_race_manager.race_finished.connect(_on_race_finished)

	if _race_manager.player_chair != null:
		_race_manager.player_chair.powerup_changed.connect(_on_powerup_changed)
		_race_manager.player_chair.collision_impact.connect(func(strength: float, _pos: Vector3):
			if _speed_lines != null:
				_speed_lines.collision_flash = maxf(_speed_lines.collision_flash, strength)
		)


func _refresh_control_visibility() -> void:
	var settings: Dictionary = SaveManager.get_data().get("settings", {})
	_gyro_enabled = bool(settings.get("gyro_steering", false))
	_fps_label.visible = bool(settings.get("show_fps", true))
	_last_gyro_sensor_state = -1
	_update_gyro_visibility()


func _update_gyro_visibility() -> void:
	if not _gyro_enabled:
		if _last_gyro_sensor_state != 0 or _gyro_badge.visible or not _steer_container.visible:
			_steer_container.visible = true
			_gyro_badge.visible = false
			_last_gyro_sensor_state = 0
		return

	var has_sensor := false
	if _race_manager != null and _race_manager.player_input != null:
		has_sensor = _race_manager.player_input.has_tilt_sensor()
	var state_int := 1 if has_sensor else 2
	if state_int == _last_gyro_sensor_state:
		return
	_last_gyro_sensor_state = state_int

	if has_sensor:
		_steer_container.visible = false
		_left_held = false
		_right_held = false
		_update_touch_steer()
		_gyro_badge.text = "GYRO STEERING ACTIVE"
		_gyro_badge.offset_top = -54
		_gyro_badge.offset_bottom = -24
		_gyro_badge.visible = true
	else:
		_steer_container.visible = true
		_gyro_badge.text = "GYRO: NO SENSOR (TOUCH FALLBACK)"
		_gyro_badge.offset_top = -204
		_gyro_badge.offset_bottom = -174
		_gyro_badge.visible = true


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_using_screen_touch = true
	elif event is InputEventMouseButton:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			_using_screen_touch = false
		return
	else:
		return

	if _touch_root == null or not _touch_root.visible or get_tree().paused:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			var act := _hit_test_touch_action(touch.position)
			if not act.is_empty():
				_finger_actions[touch.index] = act
				if act == "jump":
					if _race_manager != null and _race_manager.player_input != null:
						_race_manager.player_input.queue_touch_jump()
				elif act == "item":
					if _race_manager != null and _race_manager.player_input != null:
						_race_manager.player_input.queue_touch_powerup()
				else:
					_set_held_action(act, true)
		else:
			if _finger_actions.has(touch.index):
				var prev_act := str(_finger_actions[touch.index])
				_finger_actions.erase(touch.index)
				_release_action_if_unused(prev_act)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		var new_act := _hit_test_touch_action(drag.position)
		var prev_act := str(_finger_actions.get(drag.index, ""))
		if new_act != prev_act:
			if not prev_act.is_empty():
				_finger_actions.erase(drag.index)
				_release_action_if_unused(prev_act)
			if not new_act.is_empty() and new_act != "jump" and new_act != "item":
				_finger_actions[drag.index] = new_act
				_set_held_action(new_act, true)


func _hit_test_touch_action(pos: Vector2) -> String:
	if _left_btn != null and _left_btn.is_visible_in_tree() and _left_btn.get_global_rect().has_point(pos):
		return "left"
	if _right_btn != null and _right_btn.is_visible_in_tree() and _right_btn.get_global_rect().has_point(pos):
		return "right"
	if _gas_btn != null and _gas_btn.is_visible_in_tree() and _gas_btn.get_global_rect().has_point(pos):
		return "gas"
	if _brk_btn != null and _brk_btn.is_visible_in_tree() and _brk_btn.get_global_rect().has_point(pos):
		return "brk"
	if _drift_btn != null and _drift_btn.is_visible_in_tree() and _drift_btn.get_global_rect().has_point(pos):
		return "drift"
	if _boost_btn != null and _boost_btn.is_visible_in_tree() and _boost_btn.get_global_rect().has_point(pos):
		return "boost"
	if _jump_btn != null and _jump_btn.is_visible_in_tree() and _jump_btn.get_global_rect().has_point(pos):
		return "jump"
	if _powerup_btn != null and _powerup_btn.is_visible_in_tree() and not _powerup_btn.disabled and _powerup_btn.get_global_rect().has_point(pos):
		return "item"
	return ""


func _set_held_action(act: String, active: bool) -> void:
	match act:
		"left":
			_left_held = active
			_update_touch_steer()
		"right":
			_right_held = active
			_update_touch_steer()
		"gas":
			if _race_manager != null and _race_manager.player_input != null:
				_race_manager.player_input.touch_throttle = 1.0 if active else 0.0
		"brk":
			if _race_manager != null and _race_manager.player_input != null:
				_race_manager.player_input.touch_brake = 1.0 if active else 0.0
		"drift":
			if _race_manager != null and _race_manager.player_input != null:
				_race_manager.player_input.touch_drift = active
		"boost":
			if _race_manager != null and _race_manager.player_input != null:
				_race_manager.player_input.touch_boost = active


func _release_action_if_unused(act: String) -> void:
	if act.is_empty() or act == "jump" or act == "item":
		return
	for v in _finger_actions.values():
		if str(v) == act:
			return
	_set_held_action(act, false)


func _update_touch_steer() -> void:
	var val := (1.0 if _left_held else 0.0) - (1.0 if _right_held else 0.0)
	_set_steer_btn(val)


func _clear_touch_inputs() -> void:
	_finger_actions.clear()
	_left_held = false
	_right_held = false
	if _race_manager != null and _race_manager.player_input != null:
		_race_manager.player_input.reset_touch_state()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause_game") and _race_manager.phase != "FINISHED":
		_toggle_pause()

	if _race_manager == null:
		return

	_update_gyro_visibility()

	if _race_manager.phase == "RACING":
		_time_label.text = "TIME  %s" % RaceManager.format_time(_race_manager.race_elapsed)

	if _race_manager.player_chair != null:
		var pc := _race_manager.player_chair
		var kmh := int(round(pc.get_speed_kmh()))
		_speed_label.text = "%03d KM/H" % kmh
		_boost_bar.value = pc.get_boost_ratio() * 100.0
		_drift_badge.visible = pc.is_drifting
		if _speed_lines != null:
			var ratio := clampf((absf(pc.current_forward_speed) / maxf(pc.max_speed, 1.0) - 0.75) / 0.50, 0.0, 1.0)
			if pc.is_boosting:
				ratio = maxf(ratio, 0.72)
			_speed_lines.intensity = lerpf(_speed_lines.intensity, ratio if _race_manager.phase == "RACING" else 0.0, minf(1.0, delta * 8.0))

	if _fps_label.visible:
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_powerup_toast.visible = false

	if _countdown_hide_timer > 0.0:
		_countdown_hide_timer -= delta
		if _countdown_hide_timer <= 0.0:
			_center_banner.visible = false


func _set_steer_btn(val: float) -> void:
	if _race_manager.player_input != null:
		_race_manager.player_input.set_touch_steer(val)


func _on_phase_changed(new_phase: String) -> void:
	_intro_panel.visible = (new_phase == "INTRO")
	_touch_root.visible = (new_phase == "RACING" or new_phase == "COUNTDOWN")
	if not _touch_root.visible:
		_clear_touch_inputs()


func _on_countdown_tick(txt: String) -> void:
	if txt.is_empty():
		_center_banner.visible = false
		return
	_center_banner.text = txt
	_center_banner.visible = true
	if txt == "GO!":
		_countdown_hide_timer = 0.85
	else:
		_countdown_hide_timer = 1.2


func _on_standings_updated(standings: Array[Dictionary]) -> void:
	var total := standings.size()
	for entry in standings:
		if bool(entry.get("is_player", false)):
			var r := int(entry.get("rank", 1))
			var suffix := "TH"
			if r == 1: suffix = "ST"
			elif r == 2: suffix = "ND"
			elif r == 3: suffix = "RD"
			_pos_label.text = "%d%s / %d" % [r, suffix, total]
			break


func _on_player_lap_updated(cur: int, tot: int) -> void:
	_lap_label.text = "LAP %d/%d" % [cur, tot]
	_show_toast("LAP %d / %d" % [cur, tot])


func _on_wrong_way_changed(is_wrong: bool) -> void:
	_wrong_way_label.visible = is_wrong


func _on_powerup_changed(item_id: String) -> void:
	if item_id.is_empty():
		_powerup_btn.text = "NO ITEM"
		_powerup_btn.disabled = true
	else:
		var label := item_id.replace("_", "\n").to_upper()
		_powerup_btn.text = label
		_powerup_btn.disabled = false
		_show_toast("PICKED UP: %s!" % item_id.replace("_", " ").to_upper())


func _show_toast(msg: String) -> void:
	_powerup_toast.text = msg
	_powerup_toast.visible = true
	_toast_timer = 2.0


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	_pause_overlay.visible = paused
	_clear_touch_inputs()


func _on_race_finished(summary: Dictionary) -> void:
	_clear_touch_inputs()
	_results_overlay.visible = true
	_touch_root.visible = false
	var rank := int(summary.get("player_rank", 1))
	_results_header.text = "VICTORY! 1ST PLACE!" if rank == 1 else "FINISHED #%d" % rank
	var creds := int(summary.get("credits_earned", 0))
	var best_t := RaceManager.format_time(float(summary.get("best_lap", -1.0)))
	_results_reward.text = "+%d CREDITS  |  BEST LAP: %s" % [creds, best_t]

	for c in _results_list_box.get_children():
		c.queue_free()

	for entry in summary.get("standings", []):
		var row := Label.new()
		row.text = "#%d  %-26s  %-16s  %s" % [
			int(entry["rank"]),
			str(entry["name"]),
			str(entry["chair_name"]),
			RaceManager.format_time(float(entry["time"]))
		]
		row.add_theme_font_size_override("font_size", 18)
		row.add_theme_color_override(
			"font_color",
			Color(1.0, 0.72, 0.16) if bool(entry["is_player"]) else Color(0.86, 0.90, 0.96)
		)
		_results_list_box.add_child(row)


func _make_card(bg: Color, border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	return panel


func _make_action_button(text: String, bg: Color, min_sz: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 18)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	btn.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate()
	hover.bg_color = bg.lightened(0.14)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed := sb.duplicate()
	pressed.bg_color = bg.darkened(0.18)
	btn.add_theme_stylebox_override("pressed", pressed)
	return btn


func _make_hold_button(text: String, bg: Color, min_sz: Vector2) -> Button:
	var btn := _make_action_button(text, bg, min_sz)
	btn.focus_mode = Control.FOCUS_NONE
	return btn
