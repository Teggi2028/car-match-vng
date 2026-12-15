extends Control
## Giao diện: bàn chơi 3D (xe Việt Nam), bãi giữ xe, animation; chữ và nút vẽ 2D đè lên trên.
## Luật chơi nằm trong board.gd, file này chỉ hỏi Board rồi vẽ theo.

const COLUMN_W := 720.0  # chữ và nút luôn nằm trong cột rộng 720, canh giữa màn hình
const UI_TOP := 170.0     # phần trên cột dành cho tiêu đề, cảnh 3D nằm bên dưới
const UI_BOTTOM := 50.0

# Màu giao diện (phong cách Giấy & Mực)
const GIAY := Color("#EFE6D2")
const GIAY_DAM := Color("#E6DAC0")
const GIAY_SANG := Color("#F7F1E4")
const MUC := Color("#2A2118")
const MUC_NHAT := Color("#5C4D3C")
const VACH := Color("#D3C4A6")
const VIEN := Color("#8A7A62")
const SON := Color("#B3360B")
const SON_DAM := Color("#8F2A08")

# Màu cảnh 3D
const NHUA_DUONG := Color("#56514B")   # đường vòng quanh bàn
const NEN_O := Color("#6A645C")        # mặt bãi đỗ trong lưới, sáng hơn đường một chút
const VACH_DUONG := Color("#8C857B")
const VACH_GIUA := Color("#E9DFC6")    # vạch đứt giữa đường
const VIA_HE := Color("#C2B69E")
const BE_TONG := Color("#C9BFAC")
const LA_CAY := Color("#4E7A3E")
const LA_CAY_SANG := Color("#6A9450")
const NEN_BAI := Color("#7A736A")
const VACH_BAI := Color("#EDE5D2")

# Chữ cái trong file JSON -> loại xe
const VEHICLES := {
	"R": "res://scripts/models/xe_cuu_hoa.gd",
	"B": "res://scripts/models/xe_csgt.gd",
	"Y": "res://scripts/models/xe_cuu_thuong.gd",
	"P": "res://scripts/models/xe_tay_ga.gd",
	"O": "res://scripts/models/xe_con_tay.gd",
	"G": "res://scripts/models/xe_so.gd",
}
# Màu chưa có loại xe riêng thì dùng xe số sơn màu đó
const SPARE_COLORS := {"T": Color("#2E8C83"), "N": Color("#7A5539"), "K": Color("#D9739A")}
const XE_MAY := "res://scripts/models/xe_may.gd"
const K := preload("res://scripts/models/model_kit.gd")

const SLOT_W := 0.8       # bề ngang một chỗ trong bãi giữ xe
const ROAD := 0.9         # bề rộng đường vòng quanh bàn, xe chạy trên đó về bãi
const CORNER_R := 0.4     # bán kính cua khi xe rẽ
const DRIVE_SPEED := 13.0 # tốc độ trung bình khi chạy về bãi (ô/giây)
const CAM_PITCH := -50.0  # góc nghiêng camera (độ)
const CAR_SCALE := 0.82   # thu nhỏ xe để không lấn sang ô bên cạnh
const FACE_CAMERA := PI   # xe quay đầu về phía camera (+Z)

var board: Board
var level_number := 1
var level_name := ""
var busy := false  # đang chạy animation thì chặn chạm
var car_nodes := {}  # Vector2i -> Node3D, xe còn trên bàn
var holder_nodes: Array[Node3D] = []  # xe trong bãi, cùng thứ tự với board.holder

var column: Control
var title_label: Label
var step_label: Label
var overlay: Control

var world: Node3D
var camera: Camera3D
var level_root: Node3D  # chứa bàn, xe, bãi; dựng lại mỗi khi nạp màn
var bounds_points: Array[Vector3] = []  # các điểm cần lọt khung camera


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	column = Control.new()
	column.size = Vector2(COLUMN_W, 1280)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_build_world()
	_build_static_ui()
	get_viewport().size_changed.connect(_on_resize)
	_center_column()
	load_level(1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		load_level(level_number)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Variant = _pick_car(event.position)
		if p != null:
			_on_car_input(event, p)


func _on_resize() -> void:
	_center_column()
	_fit_camera()


func _center_column() -> void:
	var vp := get_viewport_rect().size
	column.position.x = (vp.x - COLUMN_W) / 2.0
	column.position.y = (vp.y - 1280.0) / 2.0


# ---------- Nạp màn ----------

func load_level(number: int) -> void:
	_hide_overlay()
	busy = false
	var data: Variant = Board.load_level_data(number)
	if data == null:
		_show_overlay("Không tìm thấy màn %d" % number, "Thiếu file %s." % Board.level_path(number), "Về màn 1", func(): load_level(1))
		return
	var error := Board.validate(data)
	if error != "":
		_show_overlay("Màn %d bị lỗi dữ liệu" % number, error, "Về màn 1", func(): load_level(1))
		return
	level_number = number
	level_name = data.get("name", "")
	board = Board.from_dict(data)
	_build_level()


# ---------- Dựng cảnh ----------

func _build_world() -> void:
	world = Node3D.new()
	add_child(world)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = GIAY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF3E0")
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 28, 0)
	sun.light_color = Color("#FFF1DC")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6       # bóng mềm, không viền cứng
	sun.shadow_opacity = 0.65
	sun.directional_shadow_max_distance = 40.0
	world.add_child(sun)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees = Vector3(CAM_PITCH, 0, 0)
	camera.far = 100
	world.add_child(camera)


func _build_static_ui() -> void:
	# Lề đỏ dọc kiểu sổ tay
	var margin := ColorRect.new()
	margin.color = Color(SON, 0.55)
	margin.position = Vector2(28, 0)
	margin.size = Vector2(2, 1280)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(margin)

	step_label = _label("", 22, MUC_NHAT)
	step_label.position = Vector2(60, 56)
	column.add_child(step_label)

	title_label = _label("", 44, MUC)
	title_label.position = Vector2(60, 86)
	column.add_child(title_label)

	var restart := _button("Chơi lại", false)
	restart.position = Vector2(COLUMN_W - 60 - 170, 74)
	restart.size = Vector2(170, 56)
	restart.pressed.connect(func(): load_level(level_number))
	column.add_child(restart)


func _build_level() -> void:
	if level_root:
		level_root.queue_free()
	car_nodes.clear()
	holder_nodes.clear()
	level_root = Node3D.new()
	world.add_child(level_root)

	step_label.text = "MÀN %d" % level_number
	title_label.text = level_name

	var w := float(board.width)
	var h := float(board.height)
	var n := board.holder_size
	var hz := _holder_z()
	var outer := Vector2(w + 2 * ROAD, h + 2 * ROAD)
	var holder_w := n * SLOT_W + 0.3
	# Vỉa hè bao ngoài, đường nhựa vòng quanh, mặt bãi đỗ trong lưới
	_block(level_root, Vector3(outer.x + 0.24, 0.12, outer.y + 0.24), Vector3(0, -0.07, 0), VIA_HE, 0.1)
	_block(level_root, Vector3(outer.x, 0.04, outer.y), Vector3(0, -0.02, 0), NHUA_DUONG, 0.012)
	_block(level_root, Vector3(w + 0.06, 0.04, h + 0.06), Vector3(0, -0.015, 0), NEN_O, 0.02)
	for x in board.width + 1:
		_block(level_root, Vector3(0.03, 0.004, h), Vector3(x - w / 2.0, 0.006, 0), VACH_DUONG)
	for y in board.height + 1:
		_block(level_root, Vector3(w, 0.004, 0.03), Vector3(0, 0.006, y - h / 2.0), VACH_DUONG)
	var lz := h / 2.0 + ROAD / 2.0
	# Vạch đứt sát mép ngoài đường, chừa giữa đường cho xe chạy
	var ex := outer.x / 2.0 - 0.12
	var ez := outer.y / 2.0 - 0.12
	for z in _dashes(-ez + 0.3, ez - 0.3):
		for sx in [-1, 1]:
			_block(level_root, Vector3(0.04, 0.004, 0.22), Vector3(sx * ex, 0.002, z), VACH_GIUA)
	for x in _dashes(-ex + 0.3, ex - 0.3):
		_block(level_root, Vector3(0.22, 0.004, 0.04), Vector3(x, 0.002, -ez), VACH_GIUA)

	for y in board.height:
		for x in board.width:
			var p := Vector2i(x, y)
			if board.get_cell(p) == Board.WALL:
				_planter(_cell_pos(p))
			elif board.is_car(p):
				var car := _make_vehicle(board.get_cell(p))
				car.position = _cell_pos(p)
				car.rotation.y = FACE_CAMERA
				car.scale *= CAR_SCALE
				level_root.add_child(car)
				car_nodes[p] = car

	# Bãi giữ xe ngay dưới đường vòng, nối liền mặt đường
	if holder_w > outer.x:
		# Bãi rộng hơn bàn: nối dài đoạn đường dưới cho xe chạy tới chỗ ngoài cùng
		_block(level_root, Vector3(holder_w + 0.24, 0.12, ROAD + 0.24), Vector3(0, -0.07, lz), VIA_HE, 0.1)
		_block(level_root, Vector3(holder_w, 0.04, ROAD), Vector3(0, -0.02, lz), NHUA_DUONG, 0.012)
	_block(level_root, Vector3(holder_w + 0.24, 0.12, 1.44), Vector3(0, -0.07, hz + 0.05), VIA_HE, 0.1)
	_block(level_root, Vector3(holder_w, 0.04, 1.2), Vector3(0, -0.02, hz), NEN_BAI, 0.02)
	for i in n + 1:
		_block(level_root, Vector3(0.035, 0.004, 1.0), Vector3((i - n / 2.0) * SLOT_W, 0.002, hz + 0.05), VACH_BAI)
	var sign_label := Label3D.new()
	sign_label.text = "BÃI GIỮ XE · %d CHỖ" % n
	sign_label.font_size = 64
	sign_label.pixel_size = 0.004
	sign_label.modulate = MUC_NHAT
	sign_label.outline_size = 0
	sign_label.position = Vector3(0, 0.01, hz + 1.05)
	sign_label.rotation_degrees = Vector3(-90, 0, 0)  # nằm phẳng trên mặt đất, đọc được từ camera
	level_root.add_child(sign_label)

	# Khung camera: góc bàn, góc bãi, kể cả chiều cao xe
	bounds_points.clear()
	var hx := maxf(holder_w, outer.x) / 2.0 + 0.12
	var ox := outer.x / 2.0 + 0.12
	var oz := outer.y / 2.0 + 0.12
	for corner in [Vector3(-ox, 0, -oz), Vector3(ox, 0, -oz),
			Vector3(-hx, 0, hz + 1.2), Vector3(hx, 0, hz + 1.2),
			Vector3(-hx, 0, oz), Vector3(hx, 0, oz)]:
		bounds_points.append(corner)
		bounds_points.append(corner + Vector3(0, 0.7, 0))
	_fit_camera()


## Đặt camera chiếu thẳng (orthographic) sao cho bàn và bãi lọt vùng giữa tiêu đề và đáy màn hình.
func _fit_camera() -> void:
	if bounds_points.is_empty():
		return
	var vp := get_viewport_rect().size
	var b := camera.basis
	var u_min := INF
	var u_max := -INF
	var v_min := INF
	var v_max := -INF
	for p in bounds_points:
		var u := p.dot(b.x)
		var v := p.dot(b.y)
		u_min = minf(u_min, u)
		u_max = maxf(u_max, u)
		v_min = minf(v_min, v)
		v_max = maxf(v_max, v)
	var top := column.position.y + UI_TOP
	var bottom := column.position.y + 1280.0 - UI_BOTTOM
	var avail_h := (bottom - top) / vp.y
	var avail_w := (COLUMN_W - 80.0) / vp.x
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = maxf((v_max - v_min) / avail_h, (u_max - u_min) / (avail_w * vp.x / vp.y))
	var center_frac := (top + bottom) / 2.0 / vp.y
	var u_c := (u_min + u_max) / 2.0
	var v_c := (v_min + v_max) / 2.0 + (center_frac - 0.5) * camera.size
	camera.position = b.x * u_c + b.y * v_c + b.z * 30.0


func _cell_pos(p: Vector2i) -> Vector3:
	return Vector3(p.x - (board.width - 1) / 2.0, 0, p.y - (board.height - 1) / 2.0)


func _holder_z() -> float:
	return board.height / 2.0 + ROAD + 0.62


func _slot_pos(i: int) -> Vector3:
	return Vector3((i - (board.holder_size - 1) / 2.0) * SLOT_W, 0, _holder_z())


## Ô có xe dưới con trỏ: bắn tia từ camera, lấy hộp bao xe gần nhất.
func _pick_car(screen_pos: Vector2) -> Variant:
	if camera == null:
		return null
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var best: Variant = null
	var best_d := INF
	for p in car_nodes:
		var box := AABB(_cell_pos(p) - Vector3(0.48, 0, 0.48), Vector3(0.96, 0.7, 0.96))
		var hit: Variant = box.intersects_ray(from, dir)
		if hit != null and from.distance_to(hit) < best_d:
			best_d = from.distance_to(hit)
			best = p
	return best


# ---------- Chơi ----------

func _on_car_input(event: InputEvent, p: Vector2i) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if busy or overlay != null or not car_nodes.has(p):
		return
	var car: Node3D = car_nodes[p]
	var dir := board.exit_dir(p)
	if dir == Vector2i.ZERO:
		_shake(car)
		return
	_drive_to_holder(p, dir, car)


func _drive_to_holder(p: Vector2i, dir: Vector2i, car: Node3D) -> void:
	busy = true
	var result := board.tap(p)
	car_nodes.erase(p)
	holder_nodes.insert(result.insert_at, car)

	# Các xe trong bãi dịch sang nhường chỗ
	_layout_holder(car)

	# Xe quay đầu, chạy ra đường vòng, theo đường về bãi rồi rẽ vào chỗ đỗ
	var slot := _slot_pos(result.insert_at)
	var path := _smooth_path(_route(p, dir, slot))
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		lengths.append(lengths[i - 1] + path[i].distance_to(path[i - 1]))
	var total := lengths[lengths.size() - 1]
	var t := create_tween()
	_turn(t, car, car.rotation.y, _heading(dir), 0.12)
	t.tween_method(func(s: float): _place_on_path(car, path, lengths, s), 0.0, total,
			clampf(total / DRIVE_SPEED, 0.35, 1.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	car.position = slot

	if not result.cleared.is_empty():
		var gone: Array[Node3D] = []
		for i in result.cleared:
			gone.append(holder_nodes[i])
			holder_nodes.remove_at(i)
		var pop := create_tween().set_parallel()
		for n in gone:
			pop.tween_property(n, "position:y", 0.5, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			pop.tween_property(n, "scale", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await pop.finished
		for n in gone:
			n.queue_free()
		_layout_holder()
		await get_tree().create_timer(0.12).timeout

	busy = false
	_check_end()


## Các điểm gấp khúc xe đi qua: ra mép bàn theo dir, men đường vòng xuống đoạn đường dưới, rẽ vào chỗ đỗ.
func _route(p: Vector2i, dir: Vector2i, slot: Vector3) -> Array[Vector3]:
	var lx := board.width / 2.0 + ROAD / 2.0   # tim đường hai bên
	var lz := board.height / 2.0 + ROAD / 2.0  # tim đường trên/dưới
	var start := _cell_pos(p)
	var pts: Array[Vector3] = [start]
	match dir:
		Vector2i.DOWN:
			pts.append(Vector3(start.x, 0, lz))
		Vector2i.LEFT, Vector2i.RIGHT:
			var side := float(dir.x)
			pts.append(Vector3(side * lx, 0, start.z))
			pts.append(Vector3(side * lx, 0, lz))
		Vector2i.UP:
			# Đi vòng phía gần hơn
			var side := signf(start.x) if absf(start.x) > 0.01 else (signf(slot.x) if absf(slot.x) > 0.01 else -1.0)
			pts.append(Vector3(start.x, 0, -lz))
			pts.append(Vector3(side * lx, 0, -lz))
			pts.append(Vector3(side * lx, 0, lz))
	pts.append(Vector3(slot.x, 0, lz))
	pts.append(slot)
	return pts


## Bỏ điểm trùng/thẳng hàng, bo các góc gấp thành cung (Bezier bậc 2) cho xe ôm cua.
func _smooth_path(raw: Array[Vector3]) -> PackedVector3Array:
	var pts: Array[Vector3] = [raw[0]]
	for i in range(1, raw.size()):
		if raw[i].distance_to(pts[pts.size() - 1]) > 0.01:
			pts.append(raw[i])
	var clean: Array[Vector3] = [pts[0]]
	for i in range(1, pts.size() - 1):
		var d1 := (pts[i] - clean[clean.size() - 1]).normalized()
		var d2 := (pts[i + 1] - pts[i]).normalized()
		if d1.dot(d2) < 0.999:
			clean.append(pts[i])
	if pts.size() > 1:
		clean.append(pts[pts.size() - 1])
	var out := PackedVector3Array([clean[0]])
	for i in range(1, clean.size() - 1):
		var prev := clean[i - 1]
		var cur := clean[i]
		var next := clean[i + 1]
		var r := minf(CORNER_R, minf(cur.distance_to(prev), cur.distance_to(next)) * 0.5)
		var a := cur + (prev - cur).normalized() * r
		var b := cur + (next - cur).normalized() * r
		for k in 9:
			var f := k / 8.0
			out.append(a.lerp(cur, f).lerp(cur.lerp(b, f), f))
	out.append(clean[clean.size() - 1])
	return out


## Đặt xe tại quãng đường s trên path, đầu xe xoay theo hướng đi (nội suy mượt giữa các đoạn).
func _place_on_path(car: Node3D, path: PackedVector3Array, lengths: PackedFloat32Array, s: float) -> void:
	var i := 0
	while i < path.size() - 2 and lengths[i + 1] < s:
		i += 1
	var seg := maxf(lengths[i + 1] - lengths[i], 0.0001)
	var f := clampf((s - lengths[i]) / seg, 0.0, 1.0)
	car.position = path[i].lerp(path[i + 1], f)
	var h1 := _heading_of(path[i + 1] - path[i])
	var h2 := h1
	if i + 2 < path.size():
		h2 = _heading_of(path[i + 2] - path[i + 1])
	# Đổi hướng dần từ giữa đoạn này sang giữa đoạn kế
	var target := lerp_angle(h1, h2, f - 0.5)
	if f < 0.5:
		target = lerp_angle(_heading_of(path[i] - path[i - 1]), h1, 0.5 + f) if i > 0 else h1
	car.rotation.y += wrapf(target - car.rotation.y, -PI, PI)


func _heading_of(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


func _dashes(from: float, to: float) -> Array[float]:
	var out: Array[float] = []
	var z := from
	while z <= to:
		out.append(z)
		z += 0.5
	return out


## Bồn cây bê tông bo tròn, trên có vài khóm lá.
func _planter(pos: Vector3) -> void:
	K.box(level_root, Vector3(0.84, 0.24, 0.84), pos + Vector3(0, 0.12, 0), _mat(BE_TONG), Vector3.ZERO, 0.08)
	K.box(level_root, Vector3(0.7, 0.02, 0.7), pos + Vector3(0, 0.245, 0), _mat(Color("#5E4A36")), Vector3.ZERO, 0.0)
	for b in [[Vector3(-0.12, 0.36, 0.06), 0.22, LA_CAY], [Vector3(0.13, 0.35, -0.08), 0.19, LA_CAY],
			[Vector3(0.05, 0.44, 0.08), 0.17, LA_CAY_SANG], [Vector3(-0.06, 0.42, -0.13), 0.14, LA_CAY_SANG]]:
		K.sphere(level_root, b[1], pos + b[0], _mat(b[2]), Vector3(1, 0.85, 1))


## Góc quay (quanh trục Y) để đầu xe (-Z) hướng theo dir trên lưới.
func _heading(dir: Vector2i) -> float:
	return atan2(-float(dir.x), -float(dir.y))


## Thêm bước quay xe vào tween, quay theo chiều ngắn nhất.
func _turn(t: Tween, car: Node3D, from: float, to: float, duration: float) -> void:
	var target := from + wrapf(to - from, -PI, PI)
	t.tween_method(func(a: float): car.rotation.y = a, from, target, duration)


## Tween mọi xe trong bãi về đúng chỗ của nó (trừ xe đang chạy tới).
func _layout_holder(skip: Node3D = null) -> void:
	for i in holder_nodes.size():
		var n := holder_nodes[i]
		if n != skip:
			create_tween().tween_property(n, "position", _slot_pos(i), 0.12)


func _shake(car: Node3D) -> void:
	var x := car.position.x
	var t := create_tween()
	for offset in [-0.08, 0.08, -0.05, 0.0]:
		t.tween_property(car, "position:x", x + offset, 0.04)


func _check_end() -> void:
	if board.is_won():
		if Board.load_level_data(level_number + 1) != null:
			_show_overlay("Qua màn %d" % level_number, "Bàn đã trống.", "Màn tiếp", func(): load_level(level_number + 1))
		else:
			_show_overlay("Xong hết các màn", "Đã qua %d màn." % level_number, "Chơi lại từ đầu", func(): load_level(1))
	elif board.is_lost():
		var reason := "Bãi giữ xe đã đầy." if board.holder.size() >= board.holder_size else "Không còn xe nào chạy ra được."
		_show_overlay("Thua rồi", reason, "Chơi lại", func(): load_level(level_number))


# ---------- Bảng thông báo thắng/thua ----------

func _show_overlay(title: String, message: String, action: String, on_press: Callable) -> void:
	_hide_overlay()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(MUC, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(GIAY_SANG, 16, VACH, 2, 40))
	card.custom_minimum_size = Vector2(520, 0)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	overlay.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	card.add_child(box)
	box.add_child(_label(title, 40, MUC))
	var msg := _label(message, 26, MUC_NHAT)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(msg)
	var btn := _button(action, true)
	btn.custom_minimum_size = Vector2(0, 64)
	btn.pressed.connect(on_press)
	box.add_child(btn)
	btn.grab_focus.call_deferred()


func _hide_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null


# ---------- Tiện ích tạo node ----------

func _make_vehicle(color_key: String) -> Node3D:
	var car: Node3D
	if VEHICLES.has(color_key):
		car = load(VEHICLES[color_key]).new()
	else:
		car = load(XE_MAY).new()
		car.mau = SPARE_COLORS.get(color_key, MUC_NHAT)
		car.kieu = car.Kieu.XE_SO
	return car


func _mat(color: Color) -> StandardMaterial3D:
	return K.mat(color, false, 0.85)


func _block(parent: Node3D, size: Vector3, pos: Vector3, color: Color, radius := 0.0) -> MeshInstance3D:
	return K.box(parent, size, pos, _mat(color), Vector3.ZERO, radius)


func _box(bg: Color, radius: int, border := Color.TRANSPARENT, border_w := 0, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_content_margin_all(pad)
	return s


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 26)
	if primary:
		b.add_theme_stylebox_override("normal", _box(SON, 12))
		b.add_theme_stylebox_override("hover", _box(SON_DAM, 12))
		b.add_theme_stylebox_override("pressed", _box(SON_DAM, 12))
		b.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, 12, SON, 2))
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, Color.WHITE)
	else:
		b.add_theme_stylebox_override("normal", _box(Color.TRANSPARENT, 12, VIEN, 2))
		b.add_theme_stylebox_override("hover", _box(GIAY_DAM, 12, VIEN, 2))
		b.add_theme_stylebox_override("pressed", _box(GIAY_DAM, 12, VIEN, 2))
		b.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, 12, SON, 2))
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, MUC)
	return b
