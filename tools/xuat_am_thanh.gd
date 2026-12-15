# Xuất mọi tiếng tạo bằng code ra file WAV để nghe thử.
#   godot --headless --path . --script tools/xuat_am_thanh.gd -- <thư_mục>
extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://am_thanh"
	DirAccess.make_dir_recursive_absolute(out)
	var sfx: Node = load("res://scripts/ui/sfx.gd").new()
	root.add_child(sfx)
	await process_frame
	for name in sfx._streams:
		var w: AudioStreamWAV = sfx._streams[name]
		var peak := 0
		for i in range(0, w.data.size(), 2):
			peak = maxi(peak, absi(w.data.decode_s16(i)))
		w.save_to_wav(out.path_join(name + ".wav"))
		print("%-14s %.2fs  đỉnh %d%%" % [name, w.data.size() / 2.0 / w.mix_rate, peak * 100 / 32767])
	quit()
