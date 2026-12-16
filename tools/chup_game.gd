# Chụp ảnh màn chơi để kiểm tra đồ họa (cần màn hình).
#   godot --path . --script tools/chup_game.gd -- <số_màn> <file.png> [số_lần_chạm] [giây_chờ]
# số_màn = 0: chụp menu. số_lần_chạm: chạm thử vài xe chạy ra được rồi chụp giữa lúc xe đang chạy;
# -1: chơi theo lời giải tới khi thắng; -2: chạm bừa tới khi thua (chụp bảng kết quả); -3: chụp bảng hướng dẫn màn 1.
extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var level := int(args[0]) if args.size() > 0 else 1
	var out := args[1] if args.size() > 1 else "user://game.png"
	var taps := int(args[2]) if args.size() > 2 else 0
	var wait := float(args[3]) if args.size() > 3 else 0.18
	load("res://scripts/ui/progress.gd").path = "user://progress_chup.cfg"
	var main: Control = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if level > 0:
		main.load_level(level, taps == -3)  # -3: chụp bảng hướng dẫn màn 1
	for i in 10:
		await process_frame
	if taps == -1:
		for p in Board.solve(main.board.copy()):
			main._drive_to_holder(p, main.board.exit_dir(p), main.car_nodes[p])
			while main.busy:
				await process_frame
	elif taps == -2:
		while not main.board.is_lost() and not main.board.is_won():
			var moves: Array[Vector2i] = main.board.movable_cars()
			var p: Vector2i = moves[moves.size() - 1]
			main._drive_to_holder(p, main.board.exit_dir(p), main.car_nodes[p])
			while main.busy:
				await process_frame
	for i in maxi(taps, 0):
		for p in main.car_nodes.keys():
			var dir: Vector2i = main.board.exit_dir(p)
			if dir != Vector2i.ZERO:
				main._drive_to_holder(p, dir, main.car_nodes[p])
				break
		if i < taps - 1:
			while main.busy:
				await process_frame
	if taps != 0 or level == 0:
		await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("Đã lưu ", out)
	quit()
