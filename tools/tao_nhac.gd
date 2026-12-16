# Tạo lại file nhạc nền audio/nhac_nen.wav từ hàm render() trong scripts/ui/music.gd.
# Chạy sau khi sửa giai điệu: godot --headless --path . --script tools/tao_nhac.gd
extends SceneTree


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var w: AudioStreamWAV = load("res://scripts/ui/music.gd").render()
	var peak := 0
	for i in range(0, w.data.size(), 2):
		peak = maxi(peak, absi(w.data.decode_s16(i)))
	w.save_to_wav(ProjectSettings.globalize_path("res://audio/nhac_nen.wav"))
	print("Đã tạo audio/nhac_nen.wav: %.1f giây, đỉnh %d%%, mất %d ms" % [w.data.size() / 2.0 / w.mix_rate, peak * 100 / 32767, Time.get_ticks_msec() - t0])
	quit()
