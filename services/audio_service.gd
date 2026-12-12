extends Node
## Suoni originali generati proceduralmente: relè, ventola proporzionale al carico, segnale di guasto.

const RATE := 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _fan: AudioStreamPlayer
var _fan_target_db := -80.0
var _fan_target_pitch := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX")
	_ensure_bus("Fans")
	_streams["relay"] = _make_relay()
	_streams["fault"] = _make_fault()
	_streams["click"] = _make_click()
	_streams["chime"] = _make_chime()
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_fan = AudioStreamPlayer.new()
	_fan.bus = "Fans"
	_fan.stream = _make_fan_loop()
	_fan.volume_db = -80.0
	add_child(_fan)
	apply_settings()
	if Settings.has_signal("changed"):
		Settings.changed.connect(func(_k: String) -> void: apply_settings())


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _lin(v: float) -> float:
	return linear_to_db(maxf(0.0001, v))


func apply_settings() -> void:
	var on := bool(Settings.get_value("sound"))
	AudioServer.set_bus_mute(0, not on)
	AudioServer.set_bus_volume_db(0, _lin(float(Settings.get_value("vol_master"))))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), _lin(float(Settings.get_value("vol_sfx"))))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Fans"), _lin(float(Settings.get_value("vol_fans"))))


func play(id: String, volume_db: float = 0.0) -> void:
	if not _streams.has(id):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[id]
			p.volume_db = volume_db
			p.play()
			return


## Ventole: volume proporzionale al carico, con limite complessivo.
func set_fans(machines_on: int, avg_load: float, eco: bool) -> void:
	if machines_on <= 0:
		_fan_target_db = -80.0
		return
	var level := clampf(0.25 + 0.55 * avg_load + 0.12 * float(machines_on - 1), 0.0, 0.85)
	if eco:
		level *= 0.75
	_fan_target_db = _lin(level) - 6.0
	_fan_target_pitch = 0.85 + 0.35 * avg_load
	if not _fan.playing:
		_fan.play()


## Silenzio improvviso (blackout).
func cut_fans() -> void:
	_fan_target_db = -80.0
	_fan.volume_db = -80.0
	_fan.stop()


func _process(delta: float) -> void:
	if _fan == null:
		return
	_fan.volume_db = lerpf(_fan.volume_db, _fan_target_db, clampf(delta * 2.0, 0.0, 1.0))
	_fan.pitch_scale = lerpf(_fan.pitch_scale, _fan_target_pitch, clampf(delta * 1.5, 0.0, 1.0))
	if _fan.playing and _fan_target_db <= -79.0 and _fan.volume_db < -60.0:
		_fan.stop()


# ------------------------------------------------ sintesi

func _wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


func _make_relay() -> AudioStreamWAV:
	var n := int(RATE * 0.12)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var t := float(i) / RATE
		var click := rng.randf_range(-1.0, 1.0) * exp(-t * 180.0) * 0.7
		var thump := sin(TAU * 95.0 * t) * exp(-t * 40.0) * 0.5
		var second := 0.0
		if t > 0.035:
			second = rng.randf_range(-1.0, 1.0) * exp(-(t - 0.035) * 220.0) * 0.35
		s[i] = (click + thump + second) * 0.8
	return _wav(s)


func _make_fault() -> AudioStreamWAV:
	var n := int(RATE * 0.5)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := 660.0 if t < 0.22 else 440.0
		var lt := fmod(t, 0.25)
		var env := minf(1.0, lt * 80.0) * exp(-lt * 9.0)
		s[i] = (sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.12) * env * 0.5
	return _wav(s)


func _make_click() -> AudioStreamWAV:
	var n := int(RATE * 0.04)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		s[i] = sin(TAU * 1800.0 * t) * exp(-t * 160.0) * 0.25
	return _wav(s)


func _make_chime() -> AudioStreamWAV:
	var n := int(RATE * 0.9)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := [523.25, 659.25, 783.99]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in notes.size():
			var start := k * 0.12
			if t >= start:
				var lt := t - start
				v += sin(TAU * float(notes[k]) * lt) * exp(-lt * 4.0) * 0.22
		s[i] = v
	return _wav(s)


func _make_fan_loop() -> AudioStreamWAV:
	var n := RATE * 2
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.08
		lp2 += (lp - lp2) * 0.15
		var hum := sin(TAU * 120.0 * t) * 0.18 + sin(TAU * 240.0 * t) * 0.06
		var blade := sin(TAU * 60.0 * t) * 0.05
		s[i] = (lp2 * 1.6 + hum + blade) * 0.6
	# Dissolvenza incrociata delle estremità per un ciclo senza scatti.
	var fade := int(RATE * 0.1)
	for i in fade:
		var a := float(i) / fade
		s[i] = s[i] * a + s[n - fade + i] * (1.0 - a)
	s.resize(n - fade)
	return _wav(s, true)
