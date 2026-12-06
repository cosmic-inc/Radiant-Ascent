extends Node
## Lightweight procedural SFX manager (zero external audio file bloat, 1GB RAM friendly).

const SAMPLE_RATE := 22050
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

	_streams["jump"] = _make_sweep(260.0, 560.0, 0.14, 0.28)
	_streams["dash"] = _make_noise_whoosh(0.16, 0.30)
	_streams["slash1"] = _make_noise_whoosh(0.11, 0.32, 900.0)
	_streams["slash2"] = _make_noise_whoosh(0.12, 0.35, 1150.0)
	_streams["slash3"] = _make_noise_whoosh(0.17, 0.42, 720.0)
	_streams["hit"] = _make_sweep(190.0, 65.0, 0.12, 0.45)
	_streams["ranged"] = _make_sweep(780.0, 340.0, 0.18, 0.28)
	_streams["checkpoint"] = _make_chime()


func play_sfx(name: String, pitch_jitter: float = 0.06) -> void:
	if not _streams.has(name):
		return
	var vol := float(GameManager.settings.get("sfx_volume", 0.85))
	if vol <= 0.01:
		return
	var p := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = linear_to_db(vol)
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()


func _make_sweep(f0: float, f1: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * (1.0 - t)
		var sample := clampf(sin(phase) * env * amp, -1.0, 1.0)
		data.encode_s16(i * 2, int(sample * 32767.0))
	return _wrap_wav(data)


func _make_noise_whoosh(duration: float, amp: float, tone_hz: float = 500.0) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp := 0.0
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var n := randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.28)
		phase += TAU * tone_hz / float(SAMPLE_RATE)
		var env := sin(t * PI) * (1.0 - t * 0.5)
		var sample := clampf((lp * 0.75 + sin(phase) * 0.25) * env * amp, -1.0, 1.0)
		data.encode_s16(i * 2, int(sample * 32767.0))
	return _wrap_wav(data)


func _make_chime() -> AudioStreamWAV:
	var duration := 0.45
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(count)
		var time := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 4.5)
		var s := sin(TAU * 523.25 * time) * 0.5 + sin(TAU * 659.25 * time) * 0.35 + sin(TAU * 783.99 * time) * 0.25
		var sample := clampf(s * env * 0.35, -1.0, 1.0)
		data.encode_s16(i * 2, int(sample * 32767.0))
	return _wrap_wav(data)


func _wrap_wav(pcm_16: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_16
	return wav
