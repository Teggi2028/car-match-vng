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
	_streams["drive"] = _soft(_engine(0.32))
	_streams["park"] = _tone([[520, 0.05], [780, 0.07]], "sine", 0.18)
	_streams["match"] = _tone([[784, 0.07], [988, 0.07], [1319, 0.16]], "sine", 0.4)
	_streams["blocked"] = _tone([[140, 0.07], [110, 0.09]], "square", 0.16)
	_streams["warn"] = _tone([[660, 0.06], [0, 0.04], [660, 0.06]], "square", 0.12)
	_streams["star"] = _tone([[1568, 0.05], [2093, 0.12]], "sine", 0.3)
	_streams["win"] = _tone([[523, 0.1], [659, 0.1], [784, 0.1], [1047, 0.28]], "sine", 0.4)
	_streams["lose"] = _tone([[392, 0.16], [330, 0.16], [262, 0.34]], "triangle", 0.4)
	# Tiếng riêng khi chạm từng loại xe
	# Sóng tam giác/sin, âm lượng thấp, có lọc bớt tiếng rít cho êm tai
	_streams["xe_cuu_hoa"] = _soft(_siren(560, 820, 1.0, 0.3, "triangle", 0.12))  # còi hú lên xuống
	_streams["xe_cuu_thuong"] = _tone([[880, 0.08], [700, 0.08], [880, 0.08], [700, 0.1]], "sine", 0.16)  # bíu bo
	_streams["xe_csgt"] = _whistle(0.2)                                          # còi tuýt có rung
	_streams["xe_tay_ga"] = _soft(_horn([[0.06, 0.05], [0.07, 0.0]], [520, 655], 0.11))  # bíp bíp
	_streams["xe_con_tay"] = _soft(_rev(0.3))                                    # rồ ga brừm
	_streams["xe_so"] = _soft(_horn([[0.1, 0.0]], [415, 523], 0.11))             # bim một tiếng
	_streams["match2"] = _tone([[880, 0.07], [1109, 0.07], [1319, 0.07], [1760, 0.16]], "sine", 0.4)
	_streams["match3"] = _tone([[988, 0.06], [1245, 0.06], [1480, 0.06], [1976, 0.2]], "sine", 0.4)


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
		data.append((saw * 0.7 + noise * 0.15) * env * 0.12)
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


## Còi hú: tần số dao động giữa f_lo và f_hi, cycles vòng trong dur giây.
func _siren(f_lo: float, f_hi: float, cycles: float, dur: float, kind: String, vol: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var count := int(dur * RATE)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		var f := lerpf(f_lo, f_hi, 0.5 - 0.5 * cos(t * cycles * TAU))
		phase += f / RATE
		data.append(_wave(kind, phase) * minf(1.0, t * 25.0) * minf(1.0, (1.0 - t) * 8.0) * vol)
	return _to_wav(data)


## Còi CSGT: sóng sin cao, rung nhanh (trill), thêm chút nhiễu hơi thổi.
func _whistle(dur: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var count := int(dur * RATE)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in count:
		var t := float(i) / count
		var f := 2100.0 + 150.0 * sin(t * dur * 38.0 * TAU)
		phase += f / RATE
		var env := minf(1.0, t * 20.0) * minf(1.0, (1.0 - t) * 6.0)
		data.append((sin(phase * TAU) * 0.92 + rng.randf_range(-1, 1) * 0.03) * env * 0.13)
	return _to_wav(data)


## Còi xe máy: các tiếng bíp [độ dài, nghỉ], mỗi tiếng là hợp âm hai nốt sóng vuông.
func _horn(beeps: Array, freqs: Array, vol: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	for b in beeps:
		var count := int(b[0] * RATE)
		for i in count:
			var t := float(i) / count
			var v := 0.0
			for f in freqs:
				v += _wave("triangle", f * i / float(RATE)) / freqs.size()
			data.append(v * minf(1.0, t * 40.0) * minf(1.0, (1.0 - t) * 15.0) * vol)
		for i in int(b[1] * RATE):
			data.append(0.0)
	return _to_wav(data)


## Rồ ga xe côn tay: tiếng máy tăng tốc rồi nhả, có nhịp nổ.
func _rev(dur: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var count := int(dur * RATE)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		var f := 60.0 + 140.0 * sin(minf(t * 1.6, 1.0) * PI * 0.5) - 50.0 * maxf(0.0, t - 0.7)
		phase += f / RATE
		var saw := fmod(phase, 1.0) * 2.0 - 1.0
		var pulse := 0.6 + 0.4 * sin(phase * TAU * 0.5)
		data.append(saw * pulse * minf(1.0, t * 15.0) * pow(1.0 - t, 0.8) * 0.16)
	return _to_wav(data)


## Lọc thông thấp một cực: cắt bớt tần số cao (tiếng rè, rít) để âm êm hơn.
func _soft(w: AudioStreamWAV, cutoff := 1800.0) -> AudioStreamWAV:
	var a := 1.0 - exp(-TAU * cutoff / RATE)
	var y := 0.0
	var out := PackedByteArray()
	out.resize(w.data.size())
	for i in range(0, w.data.size(), 2):
		y += (w.data.decode_s16(i) - y) * a
		out.encode_s16(i, int(y))
	w.data = out
	return w
