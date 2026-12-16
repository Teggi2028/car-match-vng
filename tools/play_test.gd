extends SceneTree
## Test tự động: mở game thật, chạm xe giống người chơi, kiểm tra thắng/thua và chuyển màn.
## Chạy: godot --headless --path . --script tools/play_test.gd

var main: Control
var failures := 0


func _init() -> void:
	var progress := load("res://scripts/ui/progress.gd")
	progress.path = "user://progress_test.cfg"
	DirAccess.remove_absolute(progress.path)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_expect(main.menu != null, "mở game thấy menu")
	main.load_level(1)

	# 1. Chơi hết các màn theo lời giải của solver
	var number := 1
	while Board.load_level_data(number) != null:
		_expect(main.level_number == number, "đang ở màn %d" % number)
		for p in Board.solve(main.board.copy()):
			await _tap(p)
		_expect(main.board.is_won(), "màn %d thắng" % number)
		_expect(main.overlay != null, "màn %d hiện bảng thắng" % number)
		main._hide_overlay()
		if Board.load_level_data(number + 1) != null:
			main.load_level(number + 1)
		number += 1

	# 2. Chạm xe bị kẹt thì không có gì xảy ra
	main.load_level(2)
	await _tap(Vector2i(1, 1))
	_expect(main.board.holder.is_empty(), "xe bị kẹt không chạy")

	# 3. Màn 5 (khay 4 ô): lấy 4 xe khác màu ở hàng trên cùng là thua
	main.load_level(5)
	for p in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]:
		await _tap(p)
	_expect(main.board.is_lost(), "khay đầy thì thua")
	_expect(main.overlay != null, "hiện bảng thua")

	print("XONG: %s" % ("tất cả đều đúng" if failures == 0 else "%d lỗi" % failures))
	quit(failures)


func _tap(p: Vector2i) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	main._on_car_input(event, p)
	while main.busy:
		await process_frame


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("SAI: " + what)
