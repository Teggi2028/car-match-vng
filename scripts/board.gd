class_name Board
extends RefCounted
## Luật chơi thuần: không vẽ gì, không animation.
## Game (main.gd) và solver (tools/solver.gd) đều dùng chung file này.

const EMPTY := "."
const WALL := "#"
const MATCH_COUNT := 3
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var width := 0
var height := 0
var cells: Array[String] = []  # cells[y * width + x]: ".", "#" hoặc chữ cái màu xe
var holder: Array[String] = []  # khay chờ, xe cùng màu nằm cạnh nhau
var holder_size := 7


# ---------- Nạp màn ----------

static func level_path(number: int) -> String:
	return "res://levels/level_%02d.json" % number


## Đọc file JSON của màn. Trả về null nếu không có file.
static func load_level_data(number: int) -> Variant:
	var path := level_path(number)
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## Kiểm tra dữ liệu màn. Trả về "" nếu hợp lệ, ngược lại là lý do lỗi.
static func validate(data: Variant) -> String:
	if not data is Dictionary or not data.has("grid"):
		return "File JSON không đọc được hoặc thiếu \"grid\"."
	var rows: Array = data["grid"]
	if rows.is_empty():
		return "\"grid\" đang rỗng."
	if int(data.get("holder_size", 7)) < MATCH_COUNT:
		return "\"holder_size\" phải từ %d trở lên." % MATCH_COUNT
	var counts := {}
	for row in rows:
		if row.length() != rows[0].length():
			return "Các hàng trong \"grid\" phải dài bằng nhau."
		for ch in row:
			if ch == EMPTY or ch == WALL:
				continue
			if ch < "A" or ch > "Z":
				return "Ký tự lạ \"%s\" trong \"grid\"." % ch
			counts[ch] = counts.get(ch, 0) + 1
	for color in counts:
		if counts[color] % MATCH_COUNT != 0:
			return "Màu %s có %d xe, phải chia hết cho %d." % [color, counts[color], MATCH_COUNT]
	return ""


static func from_dict(data: Dictionary) -> Board:
	var b := Board.new()
	var rows: Array = data["grid"]
	b.height = rows.size()
	b.width = rows[0].length()
	b.holder_size = int(data.get("holder_size", 7))
	for row in rows:
		for ch in row:
			b.cells.append(ch)
	return b


func copy() -> Board:
	var b := Board.new()
	b.width = width
	b.height = height
	b.holder_size = holder_size
	b.cells = cells.duplicate()
	b.holder = holder.duplicate()
	return b


# ---------- Hỏi trạng thái ----------

func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func get_cell(p: Vector2i) -> String:
	return cells[p.y * width + p.x]


func is_car(p: Vector2i) -> bool:
	var c := get_cell(p)
	return c != EMPTY and c != WALL


## Hướng đầu tiên xe ở ô p chạy thẳng ra mép bàn được. Vector2i.ZERO nếu bị kẹt.
func exit_dir(p: Vector2i) -> Vector2i:
	for d in DIRS:
		var q := p + d
		var clear := true
		while inside(q):
			if get_cell(q) != EMPTY:
				clear = false
				break
			q += d
		if clear:
			return d
	return Vector2i.ZERO


func cars() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in height:
		for x in width:
			if is_car(Vector2i(x, y)):
				result.append(Vector2i(x, y))
	return result


func movable_cars() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for p in cars():
		if exit_dir(p) != Vector2i.ZERO:
			result.append(p)
	return result


func is_won() -> bool:
	return cars().is_empty() and holder.is_empty()


func is_lost() -> bool:
	if holder.size() >= holder_size:
		return true  # khay đầy
	return not cars().is_empty() and movable_cars().is_empty()  # còn xe nhưng kẹt hết


# ---------- Hành động ----------

## Chạm xe ở ô p (phải gọi exit_dir trước để chắc xe chạy được).
## Trả về { "insert_at": vị trí xe vào khay, "cleared": chỉ số bị xoá trong khay, giảm dần }.
func tap(p: Vector2i) -> Dictionary:
	var color := get_cell(p)
	cells[p.y * width + p.x] = EMPTY

	# Xe mới đứng ngay sau xe cùng màu cuối cùng, không có thì đứng cuối khay.
	var insert_at := holder.size()
	for i in holder.size():
		if holder[i] == color:
			insert_at = i + 1
	holder.insert(insert_at, color)

	var same: Array[int] = []
	for i in holder.size():
		if holder[i] == color:
			same.append(i)
	var cleared: Array[int] = []
	if same.size() >= MATCH_COUNT:
		same.reverse()
		for i in same:
			holder.remove_at(i)
			cleared.append(i)
	return {"insert_at": insert_at, "cleared": cleared}


# ---------- Tìm lời giải (solver và test dùng) ----------

## Tìm một thứ tự chạm để thắng: thử lần lượt từng xe chạy được (tìm kiếm theo chiều sâu),
## nhớ các thế bàn đã biết là thua để khỏi thử lại. Trả về danh sách ô, rỗng nếu không thắng được.
static func solve(b: Board, dead_states := {}) -> Array[Vector2i]:
	if b.is_won():
		return []
	var key := "".join(b.cells)  # khay chờ suy ra được từ các xe đã đi, nên chỉ cần bàn
	if b.is_lost() or dead_states.has(key):
		return []
	for p in b.movable_cars():
		var next := b.copy()
		next.tap(p)
		if next.is_won():
			return [p]
		var rest := solve(next, dead_states)
		if not rest.is_empty():
			rest.push_front(p)
			return rest
	dead_states[key] = true
	return []
