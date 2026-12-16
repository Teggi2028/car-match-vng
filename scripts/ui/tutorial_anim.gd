# Khung hướng dẫn chuyển động lặp lại (như ảnh gif), vẽ bằng code.
# kind = 1: ngón tay chạm xe, xe chạy theo đường vòng vào bãi.
# kind = 2: ba xe cùng màu lần lượt vào bãi rồi biến mất.
extends Control

const LOOP := 3.6
const CELL := 52.0
const ROAD := 22.0
const SLOT := 40.0
const NEN := Color("#DDEBF7")
const DUONG := Color("#4B4F57")
const O := Color("#626973")
const VACH := Color("#8D939C")
const BAI := Color("#3F5A7A")
const VACH_BAI := Color("#EDE5D2")
const DO := Color("#E0352B")
const XANH := Color("#2F6FD6")
const VANG := Color("#F2B233")
const TIM := Color("#9B5FB0")

var kind := 1
var t := 0.0


func _process(delta: float) -> void:
	t = fmod(t + delta, LOOP)
	queue_redraw()


# Vị trí các phần trong khung
func _grid_origin() -> Vector2:
	return Vector2((size.x - 3 * CELL) / 2.0, 34.0)


func _cell(cx: int, cy: int) -> Vector2:
	return _grid_origin() + Vector2((cx + 0.5) * CELL, (cy + 0.5) * CELL)


func _road_bottom() -> float:
	return _grid_origin().y + 2 * CELL + ROAD / 2.0


func _slot(i: int) -> Vector2:
	return Vector2(size.x / 2.0 + (i - 1.5) * SLOT, _grid_origin().y + 2 * CELL + ROAD + 34.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NEN)
	var g := _grid_origin()
	# Đường vòng, mặt bãi đỗ, vạch ô
	draw_rect(Rect2(g - Vector2(ROAD, ROAD), Vector2(3 * CELL, 2 * CELL) + Vector2(ROAD, ROAD) * 2), DUONG)
	draw_rect(Rect2(g, Vector2(3 * CELL, 2 * CELL)), O)
	for i in 4:
		draw_line(g + Vector2(i * CELL, 0), g + Vector2(i * CELL, 2 * CELL), VACH, 1.5)
	for j in 3:
		draw_line(g + Vector2(0, j * CELL), g + Vector2(3 * CELL, j * CELL), VACH, 1.5)
	# Bãi giữ xe 4 chỗ
	var s0 := _slot(0) - Vector2(SLOT / 2.0, 26)
	draw_rect(Rect2(s0, Vector2(4 * SLOT, 52)), BAI)
	for i in 5:
		draw_line(s0 + Vector2(i * SLOT, 4), s0 + Vector2(i * SLOT, 48), VACH_BAI, 2.0)
	if kind == 1:
		_draw_tap_demo()
	else:
		_draw_match_demo()


## Khung 1: ngón tay chạm xe đỏ góc trên trái, xe chạy ra đường, vòng xuống bãi.
func _draw_tap_demo() -> void:
	var g := _grid_origin()
	_car(_cell(1, 0), 0.0, XANH)
	_car(_cell(2, 0), 0.0, VANG)
	_car(_cell(0, 1), 0.0, TIM)
	_car(_cell(1, 1), 0.0, XANH)
	_car(_cell(2, 1), 0.0, VANG)
	var top := g.y - ROAD / 2.0
	var left := g.x - ROAD / 2.0
	var path: Array[Vector2] = [_cell(0, 0), Vector2(_cell(0, 0).x, top), Vector2(left, top),
			Vector2(left, _road_bottom()), Vector2(_slot(0).x, _road_bottom()), _slot(0)]
	var drive := clampf((t - 1.1) / 1.6, 0.0, 1.0)
	var p := _along(path, _ease(drive))
	_car(p[0], p[1] if drive > 0.0 else 0.0, DO)
	# Ngón tay: bay tới xe, nhấn xuống, rồi rời đi
	var target := _cell(0, 0) + Vector2(10, 12)
	var start := Vector2(size.x - 30, size.y - 20)
	if t < 1.3:
		var k := _ease(clampf(t / 0.7, 0.0, 1.0))
		var press := 0.85 if t > 0.75 and t < 1.0 else 1.0
		_finger(start.lerp(target, k), press, 1.0 if t < 1.1 else 1.0 - (t - 1.1) / 0.2)
		if t > 0.75 and t < 1.25:
			var r := (t - 0.75) / 0.5
			draw_arc(target - Vector2(10, 12), 10 + r * 22, 0, TAU, 32, Color(1, 1, 1, 1.0 - r), 3.0, true)


## Khung 2: ba xe đỏ hàng dưới lần lượt chạy vào bãi, đủ 3 thì nảy lên và biến mất.
func _draw_match_demo() -> void:
	_car(_cell(0, 0), 0.0, XANH)
	_car(_cell(1, 0), 0.0, VANG)
	_car(_cell(2, 0), 0.0, TIM)
	var pop := clampf((t - 2.35) / 0.45, 0.0, 1.0)
	for i in 3:
		var start := _cell(i, 1)
		var path: Array[Vector2] = [start, Vector2(start.x, _road_bottom()), Vector2(_slot(i).x, _road_bottom()), _slot(i)]
		var k := clampf((t - 0.2 - i * 0.65) / 0.7, 0.0, 1.0)
		if pop >= 1.0:
			continue
		var p := _along(path, _ease(k))
		var sc := 1.0
		if pop > 0.0:
			sc = 1.0 + 0.35 * sin(pop * PI) if pop < 0.5 else (1.0 - pop) * 2.0 * 1.35
		_car(p[0], p[1] if k > 0.0 else PI, DO, sc)
	# Hạt sáng khi dọn xong
	if pop > 0.3 and t < 3.2:
		var a := clampf(1.0 - (t - 2.5) / 0.7, 0.0, 1.0)
		var r := 20.0 + (t - 2.45) * 90.0
		for j in 10:
			var dir := Vector2.from_angle(j * TAU / 10.0 + 0.3)
			draw_circle(_slot(1) + Vector2(SLOT / 2.0, 0) + dir * r, 4.0, Color(1.0, 0.82, 0.2, a))
		var txt := "Dọn xong!"
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var pos := Vector2((size.x - w) / 2.0, _slot(0).y - 40 - (t - 2.5) * 20)
		draw_string_outline(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0.1, 0.16, 0.27, a))
		draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, a))


## Xe nhìn từ trên xuống: thân bo tròn, kính, bánh. angle = 0 là đầu xe hướng lên.
func _car(pos: Vector2, angle: float, col: Color, sc := 1.0) -> void:
	if sc <= 0.01:
		return
	draw_set_transform(pos, angle, Vector2.ONE * sc)
	for x in [-13.0, 9.0]:
		for y in [-14.0, 8.0]:
			draw_rect(Rect2(Vector2(x, y), Vector2(4, 8)), Color("#1E1E1E"))
	var body := StyleBoxFlat.new()
	body.bg_color = col
	body.set_corner_radius_all(7)
	body.anti_aliasing = true
	body.shadow_color = Color(0, 0, 0, 0.25)
	body.shadow_size = 3
	body.shadow_offset = Vector2(2, 2)
	draw_style_box(body, Rect2(-11, -19, 22, 38))
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color("#22313F")
	glass.set_corner_radius_all(3)
	draw_style_box(glass, Rect2(-8, -11, 16, 7))
	draw_rect(Rect2(-8, 8, 16, 4), Color(col.darkened(0.25)))
	draw_set_transform(Vector2.ZERO)


## Ngón tay chỉ: đầu ngón tròn ở điểm chạm, thân tay phía dưới phải.
func _finger(tip: Vector2, press: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var skin := Color(1, 0.86, 0.72, alpha)
	var line := Color(0.35, 0.22, 0.15, alpha)
	draw_set_transform(tip, -0.45, Vector2.ONE * press)
	var hand := PackedVector2Array([Vector2(-7, 0), Vector2(7, 0), Vector2(8, 26), Vector2(20, 30), Vector2(22, 56), Vector2(-10, 56), Vector2(-12, 30)])
	draw_colored_polygon(hand, skin)
	hand.append(hand[0])
	draw_polyline(hand, line, 2.0, true)
	draw_circle(Vector2(0, 0), 7.0, skin)
	draw_arc(Vector2(0, 0), 7.0, PI, TAU, 16, line, 2.0, true)
	draw_set_transform(Vector2.ZERO)


## Điểm và hướng trên đường gấp khúc theo tỉ lệ quãng đường k (0..1).
func _along(path: Array[Vector2], k: float) -> Array:
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var d := k * total
	for i in path.size() - 1:
		var seg := path[i].distance_to(path[i + 1])
		if d <= seg or i == path.size() - 2:
			var f := clampf(d / maxf(seg, 0.001), 0.0, 1.0)
			var v := path[i + 1] - path[i]
			return [path[i].lerp(path[i + 1], f), atan2(v.x, -v.y)]
		d -= seg
	return [path[path.size() - 1], 0.0]


static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)
