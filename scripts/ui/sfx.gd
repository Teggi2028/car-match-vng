# Âm thanh tạo bằng code (sóng sin/vuông/nhiễu), không dùng file âm thanh ngoài.
# Gọi: sfx.play("match"). Tắt/bật: sfx.muted.
extends Node

const RATE := 22050

var muted := false
var _streams := {}
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_streams["click"] = _tone([[900, 0.04]], "sine", 0.35)
	_streams["tap"] = _sweep(380, 720, 0.09, "square", 0.18)
	_streams["drive"] = _engine(0.32)
	_streams["park"] = _tone([[520, 0.05], [780, 0.07]], "sine", 0.3)
	_streams["match"] = _tone([[784, 0.07], [988, 0.07], [1319, 0.16]], "sine", 0.4)
	_streams["blocked"] = _tone([[140, 0.07], [110, 0.09]], "square", 0.16)
	_streams["warn"] = _tone([[660, 0.06], [0, 0.04], [660, 0.06]], "square", 0.12)
	_streams["star"] = _tone([[1568, 0.05], [2093, 0.12]], "sine", 0.3)
	_streams["win"] = _tone([[523, 0.1], [659, 0.1], [784, 0.1], [1047, 0.28]], "sine", 0.4)
	_streams["lose"] = _tone([[392, 0.16], [330, 0.16], [262, 0.34]], "triangle", 0.4)


func play(name: String, pitch := 1.0) -> void:
	if muted or not _streams.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[name]
			p.pitch_scale = pitch
			p.play()
			return


func _wave(kind: String, phase: float) -> float:
	match kind:
		"square":
			return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
	return sin(phase * TAU)


## Chuỗi nốt [[tần số, giây], ...]; tần số 0 là nghỉ. Mỗi nốt có đường bao tắt dần.
func _tone(notes: Array, kind: String, vol: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	for n in notes:
		var count := int(n[1] * RATE)
		var phase := 0.0
		for i in count:
			var t := float(i) / count
			var env := minf(1.0, t * 30.0) * pow(1.0 - t, 1.6)
			phase += n[0] / float(RATE)
			data.append(0.0 if n[0] == 0 else _wave(kind, phase) * env * vol)
	return _to_wav(data)


func _sweep(f0: float, f1: float, dur: float, kind: String, vol: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var count := int(dur * RATE)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += lerpf(f0, f1, t) / RATE
		data.append(_wave(kind, phase) * minf(1.0, t * 40.0) * (1.0 - t) * vol)
	return _to_wav(data)


## Tiếng máy rồ: sóng răng cưa trầm tăng dần + chút nhiễu.
func _engine(dur: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var count := int(dur * RATE)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var noise := 0.0
	for i in count:
		var t := float(i) / count
		phase += lerpf(70.0, 150.0, sqrt(t)) / RATE
		noise = lerpf(noise, rng.randf_range(-1, 1), 0.2)
		var saw := fmod(phase, 1.0) * 2.0 - 1.0
		var env := minf(1.0, t * 12.0) * pow(1.0 - t, 1.2)
		data.append((saw * 0.6 + noise * 0.4) * env * 0.22)
	return _to_wav(data)


func _to_wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w
