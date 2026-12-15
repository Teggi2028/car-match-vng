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
const NHUA_DUONG := Color("#4A4642")
const VACH_DUONG := Color("#77716A")
const BE_TONG := Color("#B8AE9C")
const LA_CAY := Color("#3F6B35")
const NEN_BAI := Color("#6E675F")
const VACH_BAI := Color("#E8E0CC")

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

const SLOT_W := 0.8       # bề ngang một chỗ trong bãi giữ xe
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
	env.ambient_light_color = Color("#FFF6E6")
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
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
	# Mặt đường nhựa và vạch kẻ ô
	_block(level_root, Vector3(w + 0.3, 0.12, h + 0.3), Vector3(0, -0.06, 0), NHUA_DUONG)
	for x in board.width + 1:
		_block(level_root, Vector3(0.025, 0.004, h), Vector3(x - w / 2.0, 0.002, 0), VACH_DUONG)
	for y in board.height + 1:
		_block(level_root, Vector3(w, 0.004, 0.025), Vector3(0, 0.002, y - h / 2.0), VACH_DUONG)

	for y in board.height:
		for x in board.width:
			var p := Vector2i(x, y)
			if board.get_cell(p) == Board.WALL:
				# Bồn cây bê tông chắn đường
				_block(level_root, Vector3(0.86, 0.26, 0.86), _cell_pos(p) + Vector3(0, 0.13, 0), BE_TONG)
				var bush := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.32
				sm.height = 0.4
				bush.mesh = sm
				bush.material_override = _mat(LA_CAY)
				bush.position = _cell_pos(p) + Vector3(0, 0.36, 0)
				level_root.add_child(bush)
			elif board.is_car(p):
				var car := _make_vehicle(board.get_cell(p))
				car.position = _cell_pos(p)
				car.rotation.y = FACE_CAMERA
				car.scale *= CAR_SCALE
				level_root.add_child(car)
				car_nodes[p] = car

	# Bãi giữ xe phía dưới bàn
	var n := board.holder_size
	var hz := _holder_z()
	_block(level_root, Vector3(n * SLOT_W + 0.3, 0.1, 1.3), Vector3(0, -0.05, hz), NEN_BAI)
	for i in n + 1:
		_block(level_root, Vector3(0.025, 0.004, 1.1), Vector3((i - n / 2.0) * SLOT_W, 0.002, hz), VACH_BAI)
	var sign_label := Label3D.new()
	sign_label.text = "BÃI GIỮ XE · %d CHỖ" % n
	sign_label.font_size = 64
	sign_label.pixel_size = 0.004
	sign_label.modulate = MUC_NHAT
	sign_label.outline_size = 0
	sign_label.position = Vector3(0, 0.01, hz + 0.9)
	sign_label.rotation_degrees = Vector3(-90, 0, 0)  # nằm phẳng trên mặt đất, đọc được từ camera
	level_root.add_child(sign_label)

	# Khung camera: góc bàn, góc bãi, kể cả chiều cao xe
	bounds_points.clear()
	var half_slot := n * SLOT_W / 2.0 + 0.15
	for corner in [Vector3(-w / 2 - 0.15, 0, -h / 2 - 0.15), Vector3(w / 2 + 0.15, 0, -h / 2 - 0.15),
			Vector3(-half_slot, 0, hz + 1.1), Vector3(half_slot, 0, hz + 1.1),
			Vector3(-w / 2 - 0.15, 0, h / 2 + 0.15), Vector3(w / 2 + 0.15, 0, h / 2 + 0.15)]:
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
	return board.height / 2.0 + 1.25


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

	# Xe quay đầu, chạy thẳng ra mép bàn rồi vào bãi
	var last := p
	while board.inside(last + dir):
		last += dir
	var edge := _cell_pos(last + dir)
	var t := create_tween()
	_turn(t, car, car.rotation.y, _heading(dir), 0.1)
	t.tween_property(car, "position", edge, 0.05 * (last - p).length() + 0.1)
	var slot := _slot_pos(result.insert_at)
	t.tween_property(car, "position", slot, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel()
	_turn(t, car, _heading(dir), FACE_CAMERA, 0.3)
	await t.finished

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
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m


func _block(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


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
