extends Control
## Giao diện: menu chọn màn, bàn chơi 3D (xe Việt Nam), bãi giữ xe, animation, HUD và bảng thắng/thua 2D.
## Luật chơi nằm trong board.gd, file này chỉ hỏi Board rồi vẽ theo.

const COLUMN_W := 720.0  # chữ và nút luôn nằm trong cột rộng 720, canh giữa màn hình
const UI_TOP := 200.0     # phần trên cột dành cho HUD, cảnh 3D nằm bên dưới
const UI_BOTTOM := 50.0

const UI := preload("res://scripts/ui/ui_kit.gd")
const SFX := preload("res://scripts/ui/sfx.gd")
const Progress := preload("res://scripts/ui/progress.gd")
const CLOUDS := preload("res://scripts/ui/clouds.gd")
const MUSIC := preload("res://scripts/ui/music.gd")
const SCREENS := preload("res://scripts/ui/screens.gd")
const GAME_TITLE := "GỠ KẸT XE"

# Màu cảnh 3D
const NHUA_DUONG := Color("#40444C")   # đường vòng quanh bàn
const NEN_O := Color("#555B64")        # mặt bãi đỗ trong lưới, sáng hơn đường một chút
const VACH_DUONG := Color("#8D939C")
const VACH_GIUA := Color("#E9DFC6")    # vạch đứt giữa đường
const VIA_HE := Color("#B9BEC6")
const BE_TONG := Color("#C9BFAC")
const LA_CAY := Color("#4E7A3E")
const LA_CAY_SANG := Color("#6A9450")
const NEN_BAI := Color("#3F5A7A")
const VACH_BAI := Color("#EDE5D2")
const CO := Color("#4A8636")            # đảo cỏ dưới bàn
const DAT := Color("#9A6B45")           # thành đất của đảo
const CANH_BAO := Color("#E8453C")      # bãi sắp đầy
# Màu chính từng loại xe, dùng cho hạt bung khi ghép xong
const CAR_COLORS := {"R": Color("#E0352B"), "B": Color("#2F6FD6"), "Y": Color("#F4F1EA"),
		"P": Color("#9B5FB0"), "O": Color("#F08A2C"), "G": Color("#5B9A3C")}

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
const Route := preload("res://scripts/route.gd")

const SLOT_W := 0.8       # bề ngang một chỗ trong bãi giữ xe
const ROAD := 0.72        # bề rộng đường vòng quanh bàn, xe chạy trên đó về bãi
const CORNER_R := 0.32    # bán kính cua khi xe rẽ
const DRIVE_SPEED := 13.0 # tốc độ trung bình khi chạy về bãi (ô/giây)
const CAM_PITCH := -50.0  # góc nghiêng camera (độ)
const CAR_SCALE := 0.9    # thu nhỏ xe để không lấn sang ô bên cạnh
const FACE_CAMERA := PI   # xe quay đầu về phía camera (+Z)

var board: Board
var level_number := 1
var level_name := ""
var busy := false  # đang chạy animation thì chặn chạm
var car_nodes := {}  # Vector2i -> Node3D, xe còn trên bàn
var holder_nodes: Array[Node3D] = []  # xe trong bãi, cùng thứ tự với board.holder

var column: Control
var hud: Control
var level_label: Label
var name_label: Label
var cars_bar: ProgressBar
var cars_label: Label
var screens: Control  # menu và các bảng 2D (scripts/ui/screens.gd)
var overlay: Control:
	get: return screens.overlay
var menu: Control:
	get: return screens.menu
var sfx: Node
var music: AudioStreamPlayer
var total_cars := 0
var max_fill := 0  # số chỗ bãi bị chiếm nhiều nhất trong màn, dùng tính sao
var holder_mat: StandardMaterial3D
var warn_label: Label3D
var warn_tween: Tween
var bushes: Array[Node3D] = []  # khóm lá trong bồn cây, đung đưa nhẹ
var cloud_shadows: Array[MeshInstance3D] = []
var siren_red: StandardMaterial3D
var siren_blue: StandardMaterial3D
var anim_time := 0.0
var combo := 0  # số lần ghép liên tiếp, tiếng ghép cao dần
var last_match_ms := -10000

var world: Node3D
var camera: Camera3D
var level_root: Node3D  # chứa bàn, xe, bãi; dựng lại mỗi khi nạp màn
var bounds_points: Array[Vector3] = []  # các điểm cần lọt khung camera


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sfx = SFX.new()
	sfx.muted = Progress.muted()
	add_child(sfx)
	music = MUSIC.new()
	music.music_off = Progress.music_off()
	add_child(music)
	# Đèn ưu tiên nhấp nháy: chất liệu giữ riêng, không gộp vào màu đỉnh khi bake xe
	siren_red = K.mat(Color("#FF3322"), true)
	siren_blue = K.mat(Color("#2A6BFF"), true)
	siren_red.set_meta("keep", true)
	siren_blue.set_meta("keep", true)
	_build_world()
	column = Control.new()
	column.size = Vector2(COLUMN_W, 1280)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_build_hud()
	screens = SCREENS.new(self)
	add_child(screens)
	get_viewport().size_changed.connect(_on_resize)
	_center_column()
	_tune_quality()
	screens.show_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_R and menu == null:
			load_level(level_number)
		elif event.keycode == KEY_ESCAPE and menu == null:
			screens.show_menu()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if menu != null:
			return
		var p: Variant = _pick_car(event.position)
		if p != null:
			_on_car_input(event, p)


func _on_resize() -> void:
	_center_column()
	_fit_camera()
	_tune_quality()


## Khử răng cưa theo cỡ màn hình: cửa sổ nhỏ thì vẽ 3D lớn hơn rồi thu lại (mịn, rẻ hơn MSAA),
## màn hình lớn (điện thoại, web toàn màn hình) đã đủ điểm ảnh nên chỉ bật MSAA 2x cho nhẹ.
## Bản web/điện thoại hay chạy trên GPU yếu nên vẽ lớn tối đa 1,5 lần (khoảng 2,25 lần số điểm ảnh thay vì 4).
func _tune_quality() -> void:
	var vp := get_viewport()
	var max_scale := 1.5 if OS.has_feature("web") or OS.has_feature("mobile") else 2.0
	var scale := clampf(1600.0 / maxf(get_window().size.y, 1.0), 1.0, max_scale)  # theo điểm ảnh thật của cửa sổ
	vp.scaling_3d_scale = scale
	vp.msaa_3d = Viewport.MSAA_DISABLED if scale >= 1.5 else Viewport.MSAA_2X


func _center_column() -> void:
	var vp := get_viewport_rect().size
	column.position.x = (vp.x - COLUMN_W) / 2.0
	column.position.y = (vp.y - 1280.0) / 2.0


# ---------- Nạp màn ----------

## intro: mở từ menu thì màn 1 hiện bảng hướng dẫn trước khi chơi.
func load_level(number: int, intro := false) -> void:
	screens.hide_overlay()
	screens.hide_menu()
	busy = false
	var data: Variant = Board.load_level_data(number)
	if data == null:
		screens.show_message("Không tìm thấy màn %d" % number, "Thiếu file %s." % Board.level_path(number))
		return
	var error := Board.validate(data)
	if error != "":
		screens.show_message("Màn %d bị lỗi dữ liệu" % number, error)
		return
	level_number = number
	level_name = data.get("name", "")
	board = Board.from_dict(data)
	total_cars = board.cars().size()
	max_fill = 0
	_build_level()
	_update_hud()
	if intro and number == 1:
		screens.show_tutorial()


# ---------- Dựng cảnh ----------

func _build_world() -> void:
	world = Node3D.new()
	add_child(world)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	# Nền là lớp 2D phía sau (trời xanh, mây) thay cho màu trơn
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#DDE8F5")  # ánh trời hơi lạnh
	env.ambient_light_energy = 0.42
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 28, 0)
	sun.light_color = Color("#FFF6EA")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.shadow_blur = 2.2       # bóng mềm, không viền cứng
	sun.shadow_opacity = 0.65
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL  # một lớp bóng phủ cả bàn, nét hơn
	sun.directional_shadow_max_distance = 30.0
	world.add_child(sun)

	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -1
	add_child(sky_layer)
	sky_layer.add_child(UI.sky())
	sky_layer.add_child(CLOUDS.new())

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees = Vector3(CAM_PITCH, 0, 0)
	camera.far = 100
	world.add_child(camera)


## HUD trên cùng: nút về menu, bảng tên màn, nút chơi lại, thanh số xe còn lại.
func _build_hud() -> void:
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.size = Vector2(COLUMN_W, UI_TOP)
	column.add_child(hud)

	var home := UI.button("", "xanh", 34, "home")
	home.position = Vector2(28, 34)
	home.size = Vector2(104, 104)
	home.pressed.connect(func(): sfx.play("click"); screens.show_menu())
	hud.add_child(home)

	var restart := UI.button("", "vang", 34, "restart")
	restart.position = Vector2(COLUMN_W - 28 - 104, 34)
	restart.size = Vector2(104, 104)
	restart.pressed.connect(func(): sfx.play("click"); load_level(level_number))
	hud.add_child(restart)

	# Bảng tên màn ở giữa
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UI.style(UI.THE, 28, 8, UI.VIEN_THE, 10))
	plate.position = Vector2(156, 30)
	plate.size = Vector2(COLUMN_W - 312, 104)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(plate)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -4)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(box)
	level_label = UI.label("", 40, UI.CHU)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(level_label)
	name_label = UI.label("", 24, UI.CHU_PHU)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)

	# Thanh tiến độ: số xe đã dọn
	var car_icon := UI.icon("car", Color.WHITE, Color(UI.VIEN_CHU, 0.6))
	car_icon.position = Vector2(110, 140)
	car_icon.size = Vector2(64, 56)
	hud.add_child(car_icon)
	cars_bar = ProgressBar.new()
	cars_bar.show_percentage = false
	cars_bar.position = Vector2(180, 152)
	cars_bar.size = Vector2(COLUMN_W - 360, 34)
	cars_bar.add_theme_stylebox_override("background", UI.style(Color(UI.VIEN_CHU, 0.45), 17))
	var fill := UI.style(UI.VANG, 17, 0)
	fill.border_width_top = 0
	cars_bar.add_theme_stylebox_override("fill", fill)
	cars_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cars_bar)
	cars_label = UI.label("", 24, Color.WHITE, 8)
	cars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cars_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	cars_bar.add_child(cars_label)


func _update_hud() -> void:
	if board == null:
		return
	level_label.text = "MÀN %d" % level_number
	name_label.text = level_name
	var left := board.cars().size()
	cars_bar.max_value = maxi(total_cars, 1)
	create_tween().tween_property(cars_bar, "value", float(total_cars - left), 0.25).set_trans(Tween.TRANS_QUAD)
	cars_label.text = "Còn %d xe" % left if left > 0 else "Dọn xong bàn"


func _build_level() -> void:
	if level_root:
		level_root.queue_free()
	car_nodes.clear()
	holder_nodes.clear()
	bushes.clear()
	cloud_shadows.clear()
	level_root = Node3D.new()
	world.add_child(level_root)
	var ground := Node3D.new()  # mọi khối đứng yên (đảo, đường, vạch, bồn cây, bãi), cuối hàm gộp thành một lưới
	level_root.add_child(ground)

	var w := float(board.width)
	var h := float(board.height)
	var n := board.holder_size
	var hz := _holder_z()
	var outer := Vector2(w + 2 * ROAD, h + 2 * ROAD)
	var holder_w := n * SLOT_W + 0.3
	# Đảo cỏ nổi trên trời: mặt cỏ, thành đất dày bên dưới
	var island_w := maxf(outer.x, holder_w) + 0.6
	var island_top := -outer.y / 2.0 - 0.45
	var island_bottom := hz + 1.45
	var island_d := island_bottom - island_top
	var island_z := (island_top + island_bottom) / 2.0
	_block(ground, Vector3(island_w - 0.2, 0.7, island_d - 0.2), Vector3(0, -0.5, island_z), DAT, 0.3)
	_block(ground, Vector3(island_w, 0.16, island_d), Vector3(0, -0.2, island_z), CO, 0.08)
	# Vỉa hè bao ngoài, đường nhựa vòng quanh, mặt bãi đỗ trong lưới
	_block(ground, Vector3(outer.x + 0.24, 0.12, outer.y + 0.24), Vector3(0, -0.07, 0), VIA_HE, 0.1)
	_block(ground, Vector3(outer.x, 0.04, outer.y), Vector3(0, -0.02, 0), NHUA_DUONG, 0.012)
	_block(ground, Vector3(w + 0.06, 0.04, h + 0.06), Vector3(0, -0.015, 0), NEN_O, 0.02)
	for x in board.width + 1:
		_block(ground, Vector3(0.03, 0.004, h), Vector3(x - w / 2.0, 0.006, 0), VACH_DUONG)
	for y in board.height + 1:
		_block(ground, Vector3(w, 0.004, 0.03), Vector3(0, 0.006, y - h / 2.0), VACH_DUONG)
	var lz := h / 2.0 + ROAD / 2.0
	# Vạch đứt sát mép ngoài đường, chừa giữa đường cho xe chạy
	var ex := outer.x / 2.0 - 0.12
	var ez := outer.y / 2.0 - 0.12
	for z in Route.dashes(-ez + 0.3, ez - 0.3):
		for sx in [-1, 1]:
			_block(ground, Vector3(0.04, 0.004, 0.22), Vector3(sx * ex, 0.002, z), VACH_GIUA)
	for x in Route.dashes(-ex + 0.3, ex - 0.3):
		_block(ground, Vector3(0.22, 0.004, 0.04), Vector3(x, 0.002, -ez), VACH_GIUA)

	for y in board.height:
		for x in board.width:
			var p := Vector2i(x, y)
			if board.get_cell(p) == Board.WALL:
				_planter(_cell_pos(p), ground)
			elif board.is_car(p):
				var car := _make_vehicle(board.get_cell(p))
				car.position = _cell_pos(p)
				car.rotation.y = FACE_CAMERA
				car.scale *= CAR_SCALE
				level_root.add_child(car)
				K.bake(car, board.get_cell(p))
				car_nodes[p] = car

	# Bãi giữ xe ngay dưới đường vòng, nối liền mặt đường
	if holder_w > outer.x:
		# Bãi rộng hơn bàn: nối dài đoạn đường dưới cho xe chạy tới chỗ ngoài cùng
		_block(ground, Vector3(holder_w + 0.24, 0.12, ROAD + 0.24), Vector3(0, -0.07, lz), VIA_HE, 0.1)
		_block(ground, Vector3(holder_w, 0.04, ROAD), Vector3(0, -0.02, lz), NHUA_DUONG, 0.012)
	_block(ground, Vector3(holder_w + 0.24, 0.12, 1.44), Vector3(0, -0.07, hz + 0.05), VIA_HE, 0.1)
	var pad := _block(ground, Vector3(holder_w, 0.04, 1.2), Vector3(0, -0.02, hz), NEN_BAI, 0.02)
	holder_mat = _mat(NEN_BAI).duplicate()  # riêng để đổi màu khi bãi sắp đầy
	holder_mat.set_meta("keep", true)
	pad.material_override = holder_mat
	for i in n + 1:
		_block(ground, Vector3(0.035, 0.004, 1.0), Vector3((i - n / 2.0) * SLOT_W, 0.002, hz + 0.05), VACH_BAI)
	var sign_label := Label3D.new()
	sign_label.text = "BÃI GIỮ XE · %d CHỖ" % n
	sign_label.font_size = 64
	sign_label.pixel_size = 0.0055
	sign_label.modulate = Color.WHITE
	sign_label.outline_size = 12
	sign_label.outline_modulate = Color("#2E5422")
	sign_label.font = UI.font()
	sign_label.position = Vector3(0, 0.01, hz + 1.0)
	sign_label.rotation_degrees = Vector3(-90, 0, 0)  # nằm phẳng trên mặt đất, đọc được từ camera
	level_root.add_child(sign_label)

	warn_label = Label3D.new()
	warn_label.text = "BÃI SẮP ĐẦY!"
	warn_label.font = UI.font()
	warn_label.font_size = 96
	warn_label.pixel_size = 0.004
	warn_label.modulate = Color.WHITE
	warn_label.outline_size = 20
	warn_label.outline_modulate = CANH_BAO
	warn_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warn_label.no_depth_test = true
	warn_label.position = Vector3(0, 0.9, hz)
	warn_label.visible = false
	level_root.add_child(warn_label)

	_add_cloud_shadows(island_w, island_top, island_bottom)
	K.bake(ground)

	# Khung camera: góc bàn, góc bãi, kể cả chiều cao xe
	bounds_points.clear()
	# Chiều ngang chỉ cần lọt vỉa hè (đảo cỏ hai bên được phép tràn ra mép màn hình),
	# chiều dọc lấy cả đảo vì màn hình dọc còn dư chỗ.
	var ix := maxf(outer.x, holder_w) / 2.0 + 0.14
	for corner in [Vector3(-ix, -0.85, island_top), Vector3(ix, -0.85, island_top),
			Vector3(-ix, -0.85, island_bottom), Vector3(ix, -0.85, island_bottom)]:
		bounds_points.append(corner)
		bounds_points.append(corner + Vector3(0, 1.55, 0))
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
	var avail_w := (COLUMN_W - 24.0) / vp.x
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
	var color_key := board.get_cell(p)
	var result := board.tap(p)
	car_nodes.erase(p)
	holder_nodes.insert(result.insert_at, car)
	max_fill = maxi(max_fill, board.holder.size() + result.cleared.size() - (1 if result.cleared.size() > 0 else 0))
	sfx.play(_tap_sound(color_key), randf_range(0.95, 1.06))  # chỉ một tiếng mỗi lần chạm, không chồng tiếng máy
	_update_hud()
	# Nhún nhẹ như rồ ga trước khi chạy
	var base_scale := car.scale
	var squash := create_tween()
	squash.tween_property(car, "scale", base_scale * Vector3(1.08, 0.86, 1.08), 0.06)
	squash.tween_property(car, "scale", base_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Các xe trong bãi dịch sang nhường chỗ
	_layout_holder(car)

	# Xe quay đầu, chạy ra đường vòng, theo đường về bãi rồi rẽ vào chỗ đỗ
	var slot := _slot_pos(result.insert_at)
	var path := Route.smooth_path(_route(p, dir, slot), CORNER_R)
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		lengths.append(lengths[i - 1] + path[i].distance_to(path[i - 1]))
	var total := lengths[lengths.size() - 1]
	var t := create_tween()
	_turn(t, car, car.rotation.y, _heading(dir), 0.12)
	t.tween_method(func(s: float): Route.place_on_path(car, path, lengths, s), 0.0, total,
			clampf(total / DRIVE_SPEED, 0.35, 1.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	car.position = slot
	sfx.play("park", randf_range(0.9, 1.15))

	if not result.cleared.is_empty():
		var gone: Array[Node3D] = []
		for i in result.cleared:
			gone.append(holder_nodes[i])
			holder_nodes.remove_at(i)
		# Ghép liên tiếp trong vòng 3 giây thì tiếng ghép lên cao dần
		var now := Time.get_ticks_msec()
		combo = combo + 1 if now - last_match_ms < 3000 else 0
		last_match_ms = now
		sfx.play(["match", "match2", "match3"][mini(combo, 2)], 1.0 + maxi(combo - 2, 0) * 0.06)
		for n in gone:
			_burst(n.position, CAR_COLORS.get(color_key, SPARE_COLORS.get(color_key, Color.WHITE)))
		var pop := create_tween().set_parallel()
		for n in gone:
			pop.tween_property(n, "position:y", 0.5, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			pop.tween_property(n, "scale", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await pop.finished
		for n in gone:
			n.queue_free()
		_layout_holder()
		await get_tree().create_timer(0.12).timeout

	_update_warning()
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


## Bồn cây bê tông bo tròn, trên có vài khóm lá.
func _planter(pos: Vector3, ground: Node3D) -> void:
	K.box(ground, Vector3(0.84, 0.24, 0.84), pos + Vector3(0, 0.12, 0), _mat(BE_TONG), Vector3.ZERO, 0.08)
	K.box(ground, Vector3(0.7, 0.02, 0.7), pos + Vector3(0, 0.245, 0), _mat(Color("#5E4A36")), Vector3.ZERO, 0.0)
	var pivot := Node3D.new()  # gốc lắc nằm ở mặt đất bồn, khóm lá đung đưa quanh đó
	pivot.position = pos + Vector3(0, 0.25, 0)
	pivot.set_meta("phase", randf() * TAU)
	level_root.add_child(pivot)
	bushes.append(pivot)
	for b in [[Vector3(-0.12, 0.36, 0.06), 0.22, LA_CAY], [Vector3(0.13, 0.35, -0.08), 0.19, LA_CAY],
			[Vector3(0.05, 0.44, 0.08), 0.17, LA_CAY_SANG], [Vector3(-0.06, 0.42, -0.13), 0.14, LA_CAY_SANG]]:
		K.sphere(pivot, b[1], b[0] - Vector3(0, 0.25, 0), _mat(b[2]), Vector3(1, 0.85, 1))


## Cảnh không bao giờ đứng yên: xe nổ máy rung nhẹ, đèn ưu tiên nhấp nháy, cây đung đưa, bóng mây trôi.
func _process(delta: float) -> void:
	if level_root == null or not world.visible:
		return
	anim_time += delta
	var t := anim_time
	# Xe trên bàn: "thở" nhẹ như đang nổ máy, mỗi xe lệch nhịp một chút
	for car in car_nodes.values():
		var ph := float(car.get_instance_id() % 97) * 0.37
		var s := CAR_SCALE * (1.0 + 0.022 * sin(t * 7.0 + ph))
		car.scale = Vector3(CAR_SCALE, s, CAR_SCALE)
	# Đèn ưu tiên: đỏ và xanh thay nhau sáng
	var on := fmod(t * 2.2, 1.0) < 0.5
	siren_red.emission_energy_multiplier = 3.2 if on else 0.25
	siren_blue.emission_energy_multiplier = 0.25 if on else 3.2
	# Cây đung đưa theo gió
	for b in bushes:
		var ph: float = b.get_meta("phase")
		b.rotation = Vector3(0.05 * sin(t * 1.3 + ph), 0, 0.07 * sin(t * 1.7 + ph * 1.3))
	# Bóng mây trôi chậm qua bàn rồi quay lại từ mép trái
	for c in cloud_shadows:
		c.position.x += delta * c.get_meta("speed")
		if c.position.x > c.get_meta("max_x"):
			c.position.x = -c.get_meta("max_x")


## Vài mảng bóng mây mờ trôi ngang mặt bàn (vệt tối tròn, mép mềm).
func _add_cloud_shadows(w: float, top: float, bottom: float) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.1, 0.2, 0.16))
	g.set_color(1, Color(0.05, 0.1, 0.2, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.no_depth_test = false
	for i in 2:
		var mi := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(4.5, 3.0) * (1.0 + i * 0.3)
		mi.mesh = plane
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var max_x := w / 2.0 + 3.0
		mi.position = Vector3(lerpf(-max_x, max_x, 0.25 + i * 0.5), 0.03, lerpf(top, bottom, 0.3 + i * 0.4))
		mi.set_meta("speed", 0.35 + i * 0.15)
		mi.set_meta("max_x", max_x)
		level_root.add_child(mi)
		cloud_shadows.append(mi)


## Tiếng khi chạm xe: mỗi loại một tiếng (còi hú, bíu bo, tuýt còi, bíp bíp, rồ ga).
func _tap_sound(color_key: String) -> String:
	var path: String = VEHICLES.get(color_key, "res://scripts/models/xe_so.gd")
	return path.get_file().get_basename()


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
	sfx.play("blocked")
	# Ô đỏ nháy dưới xe bị kẹt
	var flash := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.92, 0.92)
	flash.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(CANH_BAO, 0.7)
	flash.material_override = m
	flash.position = Vector3(car.position.x, 0.012, car.position.z)
	level_root.add_child(flash)
	var ft := create_tween()
	ft.tween_property(m, "albedo_color:a", 0.0, 0.45)
	ft.tween_callback(flash.queue_free)

	var x := car.position.x
	var t := create_tween()
	for offset in [-0.08, 0.08, -0.05, 0.0]:
		t.tween_property(car, "position:x", x + offset, 0.04)


## Bãi chỉ còn 1 chỗ trống: chữ cảnh báo nhấp nháy, nền bãi ửng đỏ.
func _update_warning() -> void:
	var danger := board.holder.size() >= board.holder_size - 1 and not board.is_lost() and not board.is_won()
	if danger == warn_label.visible:
		return
	warn_label.visible = danger
	if warn_tween:
		warn_tween.kill()
	if danger:
		sfx.play("warn")
		warn_tween = create_tween().set_loops()
		warn_tween.tween_property(holder_mat, "albedo_color", NEN_BAI.lerp(CANH_BAO, 0.55), 0.35)
		warn_tween.parallel().tween_property(warn_label, "scale", Vector3.ONE * 1.12, 0.35)
		warn_tween.tween_property(holder_mat, "albedo_color", NEN_BAI, 0.35)
		warn_tween.parallel().tween_property(warn_label, "scale", Vector3.ONE, 0.35)
	else:
		holder_mat.albedo_color = NEN_BAI


## Hạt màu bung lên khi 3 xe ghép xong.
func _burst(pos: Vector3, color: Color) -> void:
	var fx := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.07, 0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	fx.mesh = mesh
	fx.amount = 22
	fx.one_shot = true
	fx.explosiveness = 0.95
	fx.lifetime = 0.8
	fx.direction = Vector3.UP
	fx.spread = 70
	fx.initial_velocity_min = 2.0
	fx.initial_velocity_max = 3.6
	fx.gravity = Vector3(0, -9, 0)
	fx.angular_velocity_min = -400
	fx.angular_velocity_max = 400
	fx.scale_amount_min = 0.6
	fx.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color.WHITE if color.v < 0.9 else Color("#FFD34D"))
	fx.color_initial_ramp = g
	fx.position = pos + Vector3(0, 0.3, 0)
	level_root.add_child(fx)
	fx.emitting = true
	get_tree().create_timer(1.2).timeout.connect(fx.queue_free)


func _check_end() -> void:
	if board.is_won():
		var stars := _stars()
		Progress.set_stars(level_number, stars)
		var has_next := Board.load_level_data(level_number + 1) != null
		var title := "HOÀN THÀNH!" if has_next else "XONG CẢ %d MÀN!" % level_number
		var note := "Bãi đầy nhất: %d/%d chỗ" % [max_fill, board.holder_size]
		screens.show_result(true, title, note, stars, has_next)
	elif board.is_lost():
		var reason := "Bãi giữ xe đã đầy." if board.holder.size() >= board.holder_size else "Không còn xe nào chạy ra được."
		screens.show_result(false, "HẾT CHỖ ĐỖ!" if board.holder.size() >= board.holder_size else "KẸT CỨNG!", reason, 0, false)


## Sao: bãi càng ít khi bị lấp kín càng nhiều sao. 3 sao khi luôn chừa ≥ 3 chỗ trống.
func _stars() -> int:
	var free := board.holder_size - max_fill
	if free >= 3:
		return 3
	return 2 if free >= 2 else 1


# ---------- Tiện ích tạo node ----------

func _make_vehicle(color_key: String) -> Node3D:
	var car: Node3D
	if VEHICLES.has(color_key):
		car = load(VEHICLES[color_key]).new()
	else:
		car = load(XE_MAY).new()
		car.mau = SPARE_COLORS.get(color_key, Color("#5C4D3C"))
		car.kieu = car.Kieu.XE_SO
	return car


func _mat(color: Color) -> StandardMaterial3D:
	return K.mat(color, false, 0.85)


func _block(parent: Node3D, size: Vector3, pos: Vector3, color: Color, radius := 0.0) -> MeshInstance3D:
	return K.box(parent, size, pos, _mat(color), Vector3.ZERO, radius)


func _hide_overlay() -> void:
	screens.hide_overlay()
