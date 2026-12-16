# Đo hiệu năng từng màn (cần màn hình): thời gian dựng màn, thời gian mỗi khung hình, số lệnh vẽ.
#   godot --path . --script tools/do_hieu_nang.gd
# Tắt vsync để đo đúng sức máy. Số đo thay đổi theo máy, chỉ dùng để so trước/sau khi sửa.
extends SceneTree

const FRAMES := 400


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	load("res://scripts/ui/progress.gd").path = "user://progress_do.cfg"
	var main: Control = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	print("Cửa sổ %s, scaling_3d %.2f" % [root.size, root.scaling_3d_scale])
	print("màn | dựng (ms) | khung trung vị (ms) | khung chậm 95% (ms) | lệnh vẽ | vật thể | tam giác")
	var n := 1
	while FileAccess.file_exists(Board.level_path(n)):
		var t0 := Time.get_ticks_usec()
		main.load_level(n)
		var build_ms := (Time.get_ticks_usec() - t0) / 1000.0
		for i in 30:
			await process_frame
		var dts: Array[float] = []
		var last := Time.get_ticks_usec()
		for i in FRAMES:
			await process_frame
			var now := Time.get_ticks_usec()
			var dt := (now - last) / 1000.0
			dts.append(dt)
			last = now
		dts.sort()
		var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var objs := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		var tris := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print("%d | %.1f | %.2f | %.2f | %d | %d | %d" % [n, build_ms, dts[FRAMES / 2], dts[FRAMES * 95 / 100], draws, objs, tris])
		n += 1
	quit()
