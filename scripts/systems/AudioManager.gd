extends Node

## Procedural Web/DSP-free Audio Engine generating crisp WAV streams at startup.
## Provides dynamic speed-responsive rolling wheels, drift screech, boost roar,
## collisions, countdown tones, power-ups, office ambience, and original arcade music.

const SAMPLE_RATE := 22050

var _streams: Dictionary = {}
var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _roll_player: AudioStreamPlayer
var _drift_player: AudioStreamPlayer
var _boost_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0

var master_volume: float = 0.85
var music_volume: float = 0.65
var sfx_volume: float = 0.90


func _ready() -> void:
	_setup_players()
	_generate_all_streams()
	apply_saved_volumes()


func _exit_tree() -> void:
	if _music_player:
		_music_player.stop()
		_music_player.stream = null
	stop_race_loops()
	if _ambience_player: _ambience_player.stream = null
	if _roll_player: _roll_player.stream = null
	if _drift_player: _drift_player.stream = null
	if _boost_player: _boost_player.stream = null
	for p in _sfx_pool:
		p.stop()
		p.stream = null
	_streams.clear()


func _setup_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	add_child(_ambience_player)

	_roll_player = AudioStreamPlayer.new()
	_roll_player.name = "RollPlayer"
	add_child(_roll_player)

	_drift_player = AudioStreamPlayer.new()
	_drift_player.name = "DriftPlayer"
	add_child(_drift_player)

	_boost_player = AudioStreamPlayer.new()
	_boost_player.name = "BoostPlayer"
	add_child(_boost_player)

	for i in 8:
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_sfx_pool.append(p)


func apply_saved_volumes() -> void:
	var settings: Dictionary = SaveManager.get_data().get("settings", {})
	master_volume = float(settings.get("master_volume", 0.85))
	music_volume = float(settings.get("music_volume", 0.65))
	sfx_volume = float(settings.get("sfx_volume", 0.90))
	_update_music_db()


func set_volumes(master: float, music: float, sfx: float) -> void:
	master_volume = clampf(master, 0.0, 1.0)
	music_volume = clampf(music, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	var data := SaveManager.get_data()
	var settings: Dictionary = data.get("settings", {})
	settings["master_volume"] = master_volume
	settings["music_volume"] = music_volume
	settings["sfx_volume"] = sfx_volume
	data["settings"] = settings
	SaveManager.save_data()
	_update_music_db()


func _lin_to_db(v: float) -> float:
	if v <= 0.001:
		return -80.0
	return linear_to_db(v)


func _update_music_db() -> void:
	if _music_player:
		_music_player.volume_db = _lin_to_db(master_volume * music_volume * 0.48)
	if _ambience_player:
		_ambience_player.volume_db = _lin_to_db(master_volume * sfx_volume * 0.22)


func start_music(race_intensity: bool = true) -> void:
	var key := "race_music" if race_intensity else "menu_music"
	if not _streams.has(key):
		return
	if _music_player.stream != _streams[key] or not _music_player.playing:
		_music_player.stream = _streams[key]
		_music_player.play()
	_update_music_db()


func start_race_loops() -> void:
	if _streams.has("office_ambience") and not _ambience_player.playing:
		_ambience_player.stream = _streams["office_ambience"]
		_ambience_player.play()
	if _streams.has("caster_roll"):
		_roll_player.stream = _streams["caster_roll"]
		_roll_player.volume_db = -80.0
		_roll_player.play()
	if _streams.has("drift_screech"):
		_drift_player.stream = _streams["drift_screech"]
		_drift_player.volume_db = -80.0
		_drift_player.play()
	if _streams.has("boost_loop"):
		_boost_player.stream = _streams["boost_loop"]
		_boost_player.volume_db = -80.0
		_boost_player.play()


func stop_race_loops() -> void:
	_ambience_player.stop()
	_roll_player.stop()
	_drift_player.stop()
	_boost_player.stop()


func update_chair_audio(speed_ratio: float, is_grounded: bool, drift_intensity: float, is_boosting: bool) -> void:
	var sfx_gain := master_volume * sfx_volume
	if not is_grounded:
		_roll_player.volume_db = lerpf(_roll_player.volume_db, -80.0, 0.25)
		_drift_player.volume_db = lerpf(_drift_player.volume_db, -80.0, 0.25)
	else:
		var roll_amp := clampf(speed_ratio, 0.0, 1.0) * 0.55 * sfx_gain
		_roll_player.volume_db = lerpf(_roll_player.volume_db, _lin_to_db(roll_amp), 0.2)
		_roll_player.pitch_scale = lerpf(0.70, 1.65, clampf(speed_ratio, 0.0, 1.2))

		var drift_amp := clampf(drift_intensity, 0.0, 1.0) * 0.48 * sfx_gain
		_drift_player.volume_db = lerpf(_drift_player.volume_db, _lin_to_db(drift_amp), 0.25)
		_drift_player.pitch_scale = lerpf(0.92, 1.18, clampf(speed_ratio, 0.0, 1.0))

	var boost_target := 0.52 * sfx_gain if is_boosting else 0.0
	_boost_player.volume_db = lerpf(_boost_player.volume_db, _lin_to_db(boost_target), 0.25)
	_boost_player.pitch_scale = 1.08 if is_boosting else 0.95


func play_sfx(sfx_name: String, volume_scale: float = 1.0, pitch: float = 1.0) -> void:
	if not _streams.has(sfx_name):
		return
	var player := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	player.stream = _streams[sfx_name]
	player.volume_db = _lin_to_db(master_volume * sfx_volume * volume_scale)
	player.pitch_scale = pitch
	player.play()


func _generate_all_streams() -> void:
	_streams["caster_roll"] = _gen_caster_roll()
	_streams["drift_screech"] = _gen_drift_screech()
	_streams["boost_loop"] = _gen_boost_loop()
	_streams["office_ambience"] = _gen_office_ambience()
	_streams["collision"] = _gen_collision()
	_streams["countdown_beep"] = _gen_tone(523.25, 0.22, 0.55, true)
	_streams["countdown_go"] = _gen_tone(880.0, 0.42, 0.70, true)
	_streams["powerup"] = _gen_powerup()
	_streams["jump"] = _gen_sweep(180.0, 420.0, 0.18, 0.5)
	_streams["door_swing"] = _gen_door_swing()
	_streams["ui_click"] = _gen_tone(660.0, 0.07, 0.35, true)
	_streams["finish_fanfare"] = _gen_fanfare()
	_streams["race_music"] = _gen_race_music()
	_streams["menu_music"] = _gen_menu_music()


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	for i in samples.size():
		var s := clampf(samples[i], -1.0, 1.0)
		var v := int(round(s * 32767.0))
		pcm.encode_s16(i * 2, v)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _gen_caster_roll() -> AudioStreamWAV:
	var dur := 1.0
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var rumble := sin(TAU * 58.0 * t) * 0.25 + sin(TAU * 116.0 * t) * 0.16
		var grit := (randf() * 2.0 - 1.0) * 0.35
		lp = lerpf(lp, rumble + grit, 0.18)
		var groove := 0.8 + 0.2 * sin(TAU * 12.0 * t)
		buf[i] = lp * groove * 0.6
	return _make_wav(buf, true)


func _gen_drift_screech() -> AudioStreamWAV:
	var dur := 0.8
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var bp := 0.0
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var carrier := sin(TAU * 720.0 * t + sin(TAU * 23.0 * t) * 1.4)
		var noise := (randf() * 2.0 - 1.0) * 0.45
		bp = lerpf(bp, carrier * 0.38 + noise * 0.35, 0.32)
		buf[i] = bp * 0.65
	return _make_wav(buf, true)


func _gen_boost_loop() -> AudioStreamWAV:
	var dur := 0.9
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var turbine := sin(TAU * 190.0 * t) * 0.3 + sin(TAU * 380.0 * t) * 0.15
		var air := (randf() * 2.0 - 1.0) * 0.55
		lp = lerpf(lp, turbine + air, 0.28)
		buf[i] = lp * 0.75
	return _make_wav(buf, true)


func _gen_office_ambience() -> AudioStreamWAV:
	var dur := 2.0
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var hvac := sin(TAU * 60.0 * t) * 0.15 + sin(TAU * 120.0 * t) * 0.06
		var air := (randf() * 2.0 - 1.0) * 0.18
		lp = lerpf(lp, hvac + air, 0.04)
		buf[i] = lp
	return _make_wav(buf, true)


func _gen_collision() -> AudioStreamWAV:
	var dur := 0.32
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 15.0)
		var thud := sin(TAU * lerpf(150.0, 42.0, clampf(t * 4.0, 0.0, 1.0)) * t)
		var crunch := (randf() * 2.0 - 1.0) * exp(-t * 22.0) * 0.65
		buf[i] = (thud * 0.75 + crunch) * env
	return _make_wav(buf, false)


func _gen_door_swing() -> AudioStreamWAV:
	var dur := 0.26
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0
	var hp_prev := 0.0
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var u := float(i) / float(count)
		# Crisp mechanical latch click in the opening ~35ms
		var click_env := exp(-t * 135.0)
		var latch := (sin(TAU * 1680.0 * t) * 0.52 + sin(TAU * 2920.0 * t) * 0.28 + sin(TAU * 260.0 * t) * 0.38) * click_env
		var snap_noise := (randf() * 2.0 - 1.0) * exp(-t * 180.0) * 0.45
		# Pressurized air whoosh across the swing
		var raw_noise := randf() * 2.0 - 1.0
		var hp := raw_noise - hp_prev * 0.65
		hp_prev = raw_noise
		var cutoff := lerpf(0.32, 0.08, u)
		lp = lerpf(lp, hp, cutoff)
		var whoosh_env := sin(PI * pow(u, 0.75)) * exp(-u * 1.1)
		var air_sweep := sin(TAU * lerpf(460.0, 170.0, u) * t) * 0.12 * whoosh_env
		var sample := (latch + snap_noise) * 0.65 + (lp * 0.95 + air_sweep) * whoosh_env * 0.75
		buf[i] = clampf(sample, -0.95, 0.95)
	return _make_wav(buf, false)


func _gen_tone(freq: float, dur: float, amp: float, harmonic: bool) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var env := minf(t / 0.01, 1.0) * exp(-t * (4.5 / dur))
		var s := sin(TAU * freq * t)
		if harmonic:
			s = s * 0.75 + sin(TAU * freq * 2.0 * t) * 0.25
		buf[i] = s * env * amp
	return _make_wav(buf, false)


func _gen_sweep(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase := 0.0
	for i in count:
		var u := float(i) / float(count)
		var freq := lerpf(f0, f1, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := sin(PI * u)
		buf[i] = sin(phase) * env * amp
	return _make_wav(buf, false)


func _gen_powerup() -> AudioStreamWAV:
	var dur := 0.35
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var notes := [523.25, 659.25, 783.99, 1046.5]
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var idx := mini(int(t / dur * notes.size()), notes.size() - 1)
		var f: float = notes[idx]
		var env := exp(-t * 3.5)
		buf[i] = (sin(TAU * f * t) * 0.7 + sin(TAU * f * 1.5 * t) * 0.2) * env * 0.6
	return _make_wav(buf, false)


func _gen_fanfare() -> AudioStreamWAV:
	var dur := 1.1
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var notes := [523.25, 659.25, 783.99, 1046.5]
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var note_idx := mini(int(t / 0.18), 3)
		var f: float = notes[note_idx]
		var env := exp(-maxf(t - note_idx * 0.18, 0.0) * 3.2)
		var s := sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.22
		buf[i] = s * env * 0.65
	return _make_wav(buf, false)


func _gen_race_music() -> AudioStreamWAV:
	# 136 BPM driving synth-arcade loop (4 bars = 7.058s, exact bar-aligned loop)
	var bpm := 136.0
	var beat_dur := 60.0 / bpm
	var bars := 4
	var dur := beat_dur * 4.0 * bars
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var bass_notes := [55.0, 55.0, 65.41, 73.42] # A1, A1, C2, D2
	var lead_notes := [220.0, 261.63, 293.66, 329.63, 293.66, 261.63, 220.0, 196.0]

	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var beat_pos := fmod(t / beat_dur, 1.0)
		var bar_idx := mini(int(t / (beat_dur * 4.0)), bars - 1)
		var sixteenth := int(t / (beat_dur * 0.25))

		# Kick on every beat
		var kick_f := lerpf(135.0, 44.0, minf(beat_pos * 5.0, 1.0))
		var kick := sin(TAU * kick_f * beat_pos * beat_dur) * exp(-beat_pos * 9.0) * 0.45

		# Snare on beats 2 & 4
		var bar_beat := fmod(t / beat_dur, 4.0)
		var snare := 0.0
		if (bar_beat >= 1.0 and bar_beat < 1.35) or (bar_beat >= 3.0 and bar_beat < 3.35):
			var sp := fmod(bar_beat, 1.0)
			snare = (randf() * 2.0 - 1.0) * exp(-sp * 16.0) * 0.26

		# Rolling 16th-note saw/pulse bass
		var bf: float = bass_notes[bar_idx]
		var b_phase := fmod(t * bf, 1.0)
		var b_env := 0.65 + 0.35 * exp(-fmod(t / (beat_dur * 0.25), 1.0) * 4.0)
		var bass := ((b_phase * 2.0 - 1.0) * 0.5 + sin(TAU * bf * t) * 0.5) * b_env * 0.28

		# Energetic arp lead
		var lf: float = lead_notes[sixteenth % lead_notes.size()]
		var l_env := exp(-fmod(t / (beat_dur * 0.25), 1.0) * 5.0)
		var lead := sin(TAU * lf * t) * l_env * 0.16

		buf[i] = clampf(kick + snare + bass + lead, -0.95, 0.95)
	return _make_wav(buf, true)


func _gen_menu_music() -> AudioStreamWAV:
	# Sleek nocturnal corporate-underground groove (110 BPM)
	var bpm := 110.0
	var beat_dur := 60.0 / bpm
	var dur := beat_dur * 16.0
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var chords := [
		[110.0, 164.81, 220.0, 261.63],
		[98.0, 146.83, 196.0, 246.94],
		[87.31, 130.81, 174.61, 220.0],
		[82.41, 123.47, 164.81, 196.0],
	]

	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var bar_idx := mini(int(t / (beat_dur * 4.0)), 3)
		var chord: Array = chords[bar_idx]
		var pad := 0.0
		for f in chord:
			pad += sin(TAU * float(f) * t) * 0.08
		var beat_pos := fmod(t / beat_dur, 1.0)
		var pulse := sin(TAU * float(chord[0]) * 0.5 * t) * exp(-beat_pos * 4.0) * 0.22
		buf[i] = clampf(pad + pulse, -0.9, 0.9)
	return _make_wav(buf, true)
