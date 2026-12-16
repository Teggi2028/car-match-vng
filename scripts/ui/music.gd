# Nhạc nền vui tươi tạo bằng code: 8 ô nhịp Đô trưởng (C - Am - F - G), 112 BPM, lặp vô hạn.
# Gồm giai điệu (sóng vuông mềm), bass (tam giác), hợp âm nền (sin), trống (kick, snare, hi-hat từ nhiễu).
# Dựng nhạc rất chậm (~10 giây) nên chỉ dựng một lần bằng tools/tao_nhac.gd ra audio/nhac_nen.wav; game chỉ mở file.
extends AudioStreamPlayer

const RATE := 22050
const BPM := 112.0
const VOL_DB := -13.0

# Mỗi ô nhịp 8 nốt móc đơn (số MIDI, -1 = nghỉ)
const MELODY := [
	[72, -1, 76, 79, 76, -1, 74, 72],
	[69, -1, 72, 76, 74, 72, 69, -1],
	[65, 69, 72, -1, 74, 72, 69, 67],
	[67, -1, 71, 74, 79, -1, 77, 74],
	[76, 76, -1, 79, 81, 79, 76, -1],
	[72, -1, 76, -1, 74, 72, 71, 69],
	[65, -1, 69, 72, 77, 76, 74, 72],
	[74, -1, 71, -1, 67, 69, 71, -1],
]
const CHORDS := [[48, 52, 55], [45, 48, 52], [41, 45, 48], [43, 47, 50]]  # C, Am, F, G

const FILE := "res://audio/nhac_nen.wav"  # tạo bằng tools/tao_nhac.gd từ hàm render() bên dưới

var music_off := false:
	set(v):
		music_off = v
		if v:
			stop()
		elif stream != null and not playing:
			play()


func _ready() -> void:
	volume_db = VOL_DB
	var w: AudioStreamWAV = load(FILE)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(round(w.get_length() * w.mix_rate))
	stream = w
	if not music_off:
		play()


## Dựng toàn bộ bản nhạc (chậm, ~10 giây). Chỉ gọi từ tools/tao_nhac.gd, không gọi trong game.
static func render() -> AudioStreamWAV:
	var eighth := 60.0 / BPM / 2.0
	var per := int(eighth * RATE)
	var total := per * 8 * MELODY.size()
	var data := PackedFloat32Array()
	data.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for bar in MELODY.size():
		var chord: Array = CHORDS[bar % 4]
		for step in 8:
			var start := (bar * 8 + step) * per
			var note: int = MELODY[bar][step]
			for i in per:
				var t := float(i) / RATE
				var v := 0.0
				# Giai điệu: sóng vuông pha tam giác cho bớt chói, tắt dần trong nốt
				if note >= 0:
					var f := _hz(note)
					var sq := 1.0 if fmod(t * f, 1.0) < 0.5 else -1.0
					var tri := 4.0 * absf(fmod(t * f, 1.0) - 0.5) - 1.0
					v += (sq * 0.35 + tri * 0.65) * exp(-t * 7.0) * minf(1.0, t * 200.0) * 0.13
				# Bass: nốt gốc, nảy quãng tám ở phách lẻ
				var bf := _hz(chord[0] - 12 + (12 if step % 2 == 1 else 0))
				v += (4.0 * absf(fmod(t * bf, 1.0) - 0.5) - 1.0) * exp(-t * 4.0) * minf(1.0, t * 150.0) * 0.17
				# Hợp âm nền mềm, liền mạch cả ô nhịp
				var tb := float(step * per + i) / RATE
				for n in chord:
					v += sin(TAU * _hz(n + 12) * tb) * 0.022
				# Trống
				if step % 4 == 0:  # kick phách 1, 3
					v += sin(TAU * (50.0 + 90.0 * exp(-t * 30.0)) * t) * exp(-t * 18.0) * 0.32
				if step % 4 == 2:  # snare phách 2, 4
					v += rng.randf_range(-1, 1) * exp(-t * 22.0) * 0.09
				if step % 2 == 1:  # hi-hat lệch phách
					v += rng.randf_range(-1, 1) * exp(-t * 90.0) * 0.05
				data[start + i] = v
	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in total:
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w


static func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)
