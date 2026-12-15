extends Control
## Giao diện: vẽ bàn, xe, khay chờ, animation và các nút.
## Luật chơi nằm trong board.gd, file này chỉ hỏi Board rồi vẽ theo.

const COLUMN_W := 720.0  # nội dung luôn nằm trong cột rộng 720, canh giữa màn hình
const BOARD_TOP := 190.0
const BOARD_MAX := Vector2(600, 720)
const HOLDER_TOP := 1010.0
const GAP := 8.0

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

# Màu xe theo chữ cái trong file JSON
const CAR_COLORS := {
	"R": Color("#C4442E"), "B": Color("#2F6690"), "G": Color("#5B8A3C"),
	"Y": Color("#E0B43C"), "P": Color("#7D4E8A"), "O": Color("#E07B2C"),
	"T": Color("#2E8C83"), "N": Color("#7A5539"), "K": Color("#D9739A"),
}
const LIGHT_CARS := ["Y", "O", "K"]  # xe sáng màu thì chữ dùng màu mực

var board: Board
var level_number := 1
var level_name := ""
var busy := false  # đang chạy animation thì chặn chạm
var cell_size := 0.0
var board_origin := Vector2.ZERO
var car_nodes := {}  # Vector2i -> Panel, xe còn trên bàn
var holder_nodes: Array[Panel] = []  # xe trong khay, cùng thứ tự với board.holder

var column: Control
var layer: Control  # chứa bàn, xe, khay; dựng lại mỗi khi nạp màn
var title_label: Label
var step_label: Label
var overlay: Control


func _ready() -> void:
	column = Control.new()
	column.size = Vector2(COLUMN_W, 1280)
	add_child(column)
	_build_static_ui()
	get_viewport().size_changed.connect(_center_column)
	_center_column()
	load_level(1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		load_level(level_number)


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
	_build_level_ui()


# ---------- Dựng giao diện ----------

func _build_static_ui() -> void:
	# Lề đỏ dọc kiểu sổ tay
	var margin := ColorRect.new()
	margin.color = Color(SON, 0.55)
	margin.position = Vector2(28, 0)
	margin.size = Vector2(2, 1280)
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


func _build_level_ui() -> void:
	if layer:
		layer.queue_free()
	car_nodes.clear()
	holder_nodes.clear()
	layer = Control.new()
	layer.size = column.size
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(layer)
	column.move_child(layer, 1)  # nằm dưới tiêu đề và nút

	step_label.text = "MÀN %d" % level_number
	title_label.text = level_name

	# Bàn đỗ xe: ô vuông vừa khít khung BOARD_MAX
	cell_size = floor(min(BOARD_MAX.x / board.width, BOARD_MAX.y / board.height, 110.0))
	var board_px := Vector2(board.width, board.height) * cell_size
	board_origin = Vector2((COLUMN_W - board_px.x) / 2.0, BOARD_TOP + (BOARD_MAX.y - board_px.y) / 2.0)

	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", _box(GIAY_SANG, 16, VACH, 2))
	bg.position = board_origin - Vector2(14, 14)
	bg.size = board_px + Vector2(28, 28)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)

	for y in board.height:
		for x in board.width:
			var p := Vector2i(x, y)
			var spot := Panel.new()
			spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var is_wall := board.get_cell(p) == Board.WALL
			spot.add_theme_stylebox_override("panel", _box(VIEN if is_wall else GIAY_DAM, 8))
			spot.position = _cell_pos(p)
			spot.size = Vector2.ONE * (cell_size - GAP)
			layer.add_child(spot)
			if board.is_car(p):
				var car := _make_car(board.get_cell(p))
				car.position = _cell_pos(p)
				car.size = Vector2.ONE * (cell_size - GAP)
				car.gui_input.connect(_on_car_input.bind(p))
				layer.add_child(car)
				car_nodes[p] = car

	# Khay chờ
	var holder_label := _label("KHAY CHỜ · %d Ô" % board.holder_size, 20, MUC_NHAT)
	holder_label.position = Vector2(60, HOLDER_TOP - 44)
	layer.add_child(holder_label)
	for i in board.holder_size:
		var slot := Panel.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override("panel", _box(GIAY_SANG, 10, VIEN, 2))
		slot.position = _slot_pos(i)
		slot.size = Vector2.ONE * _slot_size()
		layer.add_child(slot)


func _cell_pos(p: Vector2i) -> Vector2:
	return board_origin + Vector2(p) * cell_size + Vector2.ONE * GAP / 2.0


func _slot_size() -> float:
	var n := board.holder_size
	return floor(min(84.0, (COLUMN_W - 120.0 - GAP * (n - 1)) / n))


func _slot_pos(i: int) -> Vector2:
	var s := _slot_size()
	var total := s * board.holder_size + GAP * (board.holder_size - 1)
	return Vector2((COLUMN_W - total) / 2.0 + i * (s + GAP), HOLDER_TOP)


# ---------- Chơi ----------

func _on_car_input(event: InputEvent, p: Vector2i) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if busy or overlay != null:
		return
	var car: Panel = car_nodes[p]
	var dir := board.exit_dir(p)
	if dir == Vector2i.ZERO:
		_shake(car)
		return
	_drive_to_holder(p, dir, car)


func _drive_to_holder(p: Vector2i, dir: Vector2i, car: Panel) -> void:
	busy = true
	var result := board.tap(p)
	car_nodes.erase(p)
	car.mouse_filter = Control.MOUSE_FILTER_IGNORE
	car.move_to_front()
	holder_nodes.insert(result.insert_at, car)

	# Các xe trong khay dịch sang nhường chỗ
	_layout_holder(car)

	# Xe chạy thẳng ra mép bàn rồi vào khay
	var last := p
	while board.inside(last + dir):
		last += dir
	var edge := _cell_pos(last + dir)
	var t := create_tween()
	t.tween_property(car, "position", edge, 0.04 * (last - p).length() + 0.08)
	t.tween_property(car, "position", _slot_pos(result.insert_at), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(car, "size", Vector2.ONE * _slot_size(), 0.18)
	await t.finished

	if not result.cleared.is_empty():
		var gone: Array[Panel] = []
		for i in result.cleared:
			gone.append(holder_nodes[i])
			holder_nodes.remove_at(i)
		var pop := create_tween().set_parallel()
		for n in gone:
			n.pivot_offset = n.size / 2.0
			pop.tween_property(n, "scale", Vector2.ZERO, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await pop.finished
		for n in gone:
			n.queue_free()
		_layout_holder()
		await get_tree().create_timer(0.12).timeout

	busy = false
	_check_end()


## Tween mọi xe trong khay về đúng ô của nó (trừ xe đang chạy tới).
func _layout_holder(skip: Panel = null) -> void:
	for i in holder_nodes.size():
		var n := holder_nodes[i]
		if n != skip:
			create_tween().tween_property(n, "position", _slot_pos(i), 0.12)


func _shake(car: Panel) -> void:
	var x := car.position.x
	var t := create_tween()
	for offset in [-7.0, 7.0, -4.0, 0.0]:
		t.tween_property(car, "position:x", x + offset, 0.04)


func _check_end() -> void:
	if board.is_won():
		if Board.load_level_data(level_number + 1) != null:
			_show_overlay("Qua màn %d" % level_number, "Bàn đã trống.", "Màn tiếp", func(): load_level(level_number + 1))
		else:
			_show_overlay("Xong hết các màn", "Đã qua %d màn." % level_number, "Chơi lại từ đầu", func(): load_level(1))
	elif board.is_lost():
		var reason := "Khay chờ đã đầy." if board.holder.size() >= board.holder_size else "Không còn xe nào chạy ra được."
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

func _make_car(color_key: String) -> Panel:
	var color: Color = CAR_COLORS.get(color_key, MUC_NHAT)
	var car := Panel.new()
	var style := _box(color, 12)
	style.border_width_bottom = 6  # viền dưới đậm hơn cho xe có khối
	style.border_color = color.darkened(0.3)
	car.add_theme_stylebox_override("panel", style)
	# Chữ cái để người mù màu vẫn phân biệt được
	var letter := _label(color_key, 28, MUC if color_key in LIGHT_CARS else Color.WHITE)
	letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	car.add_child(letter)
	return car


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
