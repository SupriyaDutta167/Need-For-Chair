class_name PlayerInputSource
extends InputSource

## Combines desktop keyboard/gamepad, Android touchscreen HUD buttons, and optional gyroscope steering.

var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_steer: float = 0.0
var touch_drift: bool = false
var touch_boost: bool = false
var touch_jump_queued: bool = false
var touch_powerup_queued: bool = false

var use_gyro: bool = false
var gyro_sensitivity: float = 1.4
var _smooth_steer: float = 0.0
var _accel_smooth := Vector3.ZERO


func _ready() -> void:
	refresh_settings()


func refresh_settings() -> void:
	var settings: Dictionary = SaveManager.get_data().get("settings", {})
	use_gyro = bool(settings.get("gyro_steering", false))
	gyro_sensitivity = float(settings.get("gyro_sensitivity", 1.4))


func reset_touch_state() -> void:
	touch_throttle = 0.0
	touch_brake = 0.0
	touch_steer = 0.0
	touch_drift = false
	touch_boost = false
	touch_jump_queued = false
	touch_powerup_queued = false


func has_tilt_sensor() -> bool:
	return Input.get_gravity().length_squared() > 0.1 or Input.get_accelerometer().length_squared() > 0.1


func set_touch_steer(val: float) -> void:
	touch_steer = clampf(val, -1.0, 1.0)


func queue_touch_jump() -> void:
	touch_jump_queued = true


func queue_touch_powerup() -> void:
	touch_powerup_queued = true


func get_input_packet(delta: float) -> ChairInputPacket:
	var pkt := ChairInputPacket.new()

	var kb_throttle := 1.0 if Input.is_action_pressed("accelerate") else 0.0
	var kb_brake := 1.0 if Input.is_action_pressed("brake") else 0.0
	var kb_steer := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")

	pkt.throttle = maxf(kb_throttle, touch_throttle)
	pkt.brake = maxf(kb_brake, touch_brake)

	var raw_steer := 0.0
	if absf(kb_steer) > 0.01:
		raw_steer = kb_steer
	elif absf(touch_steer) > 0.01:
		raw_steer = touch_steer
	elif use_gyro:
		var grav := Input.get_gravity()
		if grav.length_squared() <= 0.1:
			var accel := Input.get_accelerometer()
			if accel.length_squared() > 0.1:
				if _accel_smooth == Vector3.ZERO:
					_accel_smooth = accel
				else:
					_accel_smooth = _accel_smooth.lerp(accel, minf(1.0, delta * 10.0))
				grav = _accel_smooth
		if grav.length_squared() > 0.1:
			# In landscape orientation on Android, tilting left/right tilts gravity along X
			var orient := DisplayServer.screen_get_orientation()
			var axis_val := grav.x if orient == DisplayServer.SCREEN_REVERSE_LANDSCAPE else -grav.x
			var tilt := clampf((axis_val / 9.81) * gyro_sensitivity, -1.0, 1.0)
			if absf(tilt) > 0.06:
				raw_steer = signf(tilt) * clampf((absf(tilt) - 0.06) / 0.94, 0.0, 1.0)

	_smooth_steer = lerpf(_smooth_steer, clampf(raw_steer, -1.0, 1.0), minf(1.0, delta * 14.0))
	pkt.steer = _smooth_steer

	pkt.drift = Input.is_action_pressed("drift") or touch_drift
	pkt.boost = Input.is_action_pressed("boost") or touch_boost
	pkt.jump = Input.is_action_just_pressed("jump") or touch_jump_queued
	pkt.use_powerup = Input.is_action_just_pressed("use_powerup") or touch_powerup_queued

	touch_jump_queued = false
	touch_powerup_queued = false
	return pkt
