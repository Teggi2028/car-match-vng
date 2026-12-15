extends SceneTree
## Công cụ kiểm tra màn (điểm cộng của đề bài).
## Chạy: godot --headless --path . --script tools/solver.gd
##
## Với mỗi màn, in ra:
## - Có giải được không, và một lời giải (thứ tự chạm xe).
## - Tỉ lệ thắng khi chạm ngẫu nhiên: thấp nghĩa là màn khó, phải suy nghĩ.
## Số bước tối thiểu luôn bằng số xe (mỗi lần chạm lấy đi đúng 1 xe), nên không cần tìm.

const RANDOM_GAMES := 2000

func _init() -> void:
	var number := 1
	while Board.load_level_data(number) != null:
		_check_level(number)
		number += 1
	if number == 1:
		print("Không tìm thấy file màn nào trong levels/.")
	quit()


func _check_level(number: int) -> void:
	var data: Variant = Board.load_level_data(number)
	var error := Board.validate(data)
	if error != "":
		print("Màn %d: LỖI DỮ LIỆU - %s" % [number, error])
		return
	var board := Board.from_dict(data)
	var solution := Board.solve(board)
	var win_rate := _random_win_rate(board)
	print("Màn %d \"%s\": %d xe, khay %d ô" % [number, data.get("name", ""), board.cars().size(), board.holder_size])
	if solution.is_empty() and not board.cars().is_empty():
		print("  KHÔNG GIẢI ĐƯỢC")
	else:
		print("  Giải được. Một lời giải (cột,hàng): %s" % ", ".join(solution.map(func(p): return "%d,%d" % [p.x, p.y])))
	print("  Chạm ngẫu nhiên thắng %.1f%%, chơi tham lam thắng %.1f%% (%d ván mỗi kiểu)" % [win_rate * 100.0, _random_win_rate(board, true) * 100.0, RANDOM_GAMES])


func _random_win_rate(start: Board, greedy := false) -> float:
	var wins := 0
	for i in RANDOM_GAMES:
		var b := start.copy()
		while not b.is_won() and not b.is_lost():
			var moves := b.movable_cars()
			if greedy:
				moves = _greedy_moves(b, moves)
			b.tap(moves.pick_random())
		if b.is_won():
			wins += 1
	return float(wins) / RANDOM_GAMES


func _greedy_moves(b: Board, moves: Array[Vector2i]) -> Array[Vector2i]:
	var best_color := ""
	var best_count := 0
	for color in b.holder:
		if b.holder.count(color) > best_count:
			best_color = color
			best_count = b.holder.count(color)
	var good := moves.filter(func(p): return b.get_cell(p) == best_color)
	if good.is_empty():
		good = moves.filter(func(p): return b.get_cell(p) in b.holder)
	return good if not good.is_empty() else moves
