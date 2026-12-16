extends Control
## Các bảng 2D phủ lên cảnh chơi: menu chính, bảng thắng/thua, bảng cách chơi, bảng lỗi.
## Nằm trên cùng (con cuối của main), phủ kín màn hình nhưng không chặn chạm khi không có bảng.

const UI := preload("res://scripts/ui/ui_kit.gd")
const Progress := preload("res://scripts/ui/progress.gd")
const TUTORIAL := preload("res://scripts/ui/tutorial_anim.gd")

var game  # main.gd: gọi load_level, dùng sfx, music, ẩn/hiện cảnh 3D
var overlay: Control
var menu: Control


func _init(main) -> void:
	game = main
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# ---------- Bảng thắng/thua ----------

func show_result(won: bool, title: String, message: String, stars: int, has_next: bool) -> void:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	if won:
		game.sfx.play("win")
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		row.custom_minimum_size.y = 150
		body.add_child(row)
		var star_nodes: Array[Control] = []
		for i in 3:
			var st := UI.icon("star", Color("#DCE3EC"))
			st.custom_minimum_size = Vector2(130, 130) if i == 1 else Vector2(108, 108)
			st.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if i == 1 else Control.SIZE_SHRINK_END
			row.add_child(st)
			star_nodes.append(st)
		_animate_stars(star_nodes, stars)
	else:
		game.sfx.play("lose")
		var sad := UI.icon("car", UI.XAM_DAM)
		sad.custom_minimum_size = Vector2(0, 120)
		body.add_child(sad)
	var msg := UI.label(message, 28, UI.CHU_PHU)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(msg)

	var main_btn: Button
	if won and has_next:
		main_btn = UI.button("MÀN TIẾP", "xanh_la", 40)
		main_btn.pressed.connect(func(): game.sfx.play("click"); game.load_level(game.level_number + 1))
	elif won:
		main_btn = UI.button("VỀ MENU", "xanh_la", 40)
		main_btn.pressed.connect(func(): game.sfx.play("click"); show_menu())
	else:
		main_btn = UI.button("CHƠI LẠI", "vang", 40)
		main_btn.pressed.connect(func(): game.sfx.play("click"); game.load_level(game.level_number))
	main_btn.custom_minimum_size = Vector2(0, 112)
	body.add_child(main_btn)

	var small := HBoxContainer.new()
	small.alignment = BoxContainer.ALIGNMENT_CENTER
	small.add_theme_constant_override("separation", 24)
	body.add_child(small)
	var home := UI.button("", "xanh", 34, "home")
	home.custom_minimum_size = Vector2(104, 100)
	home.pressed.connect(func(): game.sfx.play("click"); show_menu())
	small.add_child(home)
	if won:
		var again := UI.button("", "vang", 34, "restart")
		again.custom_minimum_size = Vector2(104, 100)
		again.pressed.connect(func(): game.sfx.play("click"); game.load_level(game.level_number))
		small.add_child(again)

	_open_card(title, UI.XANH_LA if won else UI.DO, UI.XANH_LA_DAM if won else UI.DO_DAM, body)
	if won:
		_confetti()


## Bảng cách chơi: hai khung chuyển động lặp lại, đánh số 1 và 2.
func show_tutorial() -> void:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 26)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	for i in 2:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		row.add_child(col)
		var frame := PanelContainer.new()
		var fs := UI.style(UI.THE_NHAT, 22, 6, UI.VIEN_THE, 0)
		frame.add_theme_stylebox_override("panel", fs)
		frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		col.add_child(frame)
		var anim: Control = TUTORIAL.new()
		anim.kind = i + 1
		anim.custom_minimum_size = Vector2(270, 250)
		frame.add_child(anim)
		var badge := UI.label(str(i + 1), 30, Color.WHITE, 8, UI.XANH_DAM)
		badge.position = Vector2(12, 6)
		anim.add_child(badge)  # anim không phải container nên giữ đúng vị trí góc trên trái
		var cap := UI.label("Chạm xe có đường ra" if i == 0 else "Đủ 3 xe cùng loại\nlà dọn được", 26, UI.CHU)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.custom_minimum_size.y = 72
		col.add_child(cap)
	var note := UI.label("Bãi đầy mà chưa ghép được là thua", 24, UI.CHU_PHU)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(note)
	var go := UI.button("VÀO CHƠI", "xanh_la", 40)
	go.custom_minimum_size = Vector2(0, 112)
	go.pressed.connect(func(): game.sfx.play("click"); hide_overlay())
	body.add_child(go)
	_open_card("CÁCH CHƠI", UI.XANH, UI.XANH_DAM, body)


## Lỗi dữ liệu màn: bảng chỉ có nút về menu.
func show_message(title: String, message: String) -> void:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	var msg := UI.label(message, 28, UI.CHU_PHU)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(msg)
	var btn := UI.button("VỀ MENU", "xanh", 36)
	btn.custom_minimum_size = Vector2(0, 104)
	btn.pressed.connect(func(): show_menu())
	body.add_child(btn)
	_open_card(title, UI.DO, UI.DO_DAM, body)


## Khung bảng chung: nền tối mờ, thẻ trắng nảy lên, dải tiêu đề màu.
func _open_card(title: String, ribbon: Color, ribbon_edge: Color, body: Control) -> void:
	hide_overlay()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.1, 0.18, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.55, 0.25)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := PanelContainer.new()
	var st := UI.style(UI.THE, 40, 14, UI.VIEN_THE, 40)
	st.content_margin_top = 0
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(580, 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 26)
	card.add_child(col)

	var rib := PanelContainer.new()
	var rs := UI.style(ribbon, 28, 10, ribbon_edge, 14)
	rs.expand_margin_left = 28
	rs.expand_margin_right = 28
	rs.expand_margin_top = 28
	rib.add_theme_stylebox_override("panel", rs)
	col.add_child(rib)
	var tl := UI.label(title, 52, Color.WHITE, 14, ribbon_edge.darkened(0.3))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rib.add_child(tl)
	col.add_child(body)

	# Thẻ nảy từ nhỏ ra
	card.modulate.a = 0.0
	card.scale = Vector2.ONE * 0.6
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	card.pivot_offset = card.size / 2.0
	var t := create_tween().set_parallel()
	t.tween_property(card, "modulate:a", 1.0, 0.18)
	t.tween_property(card, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate_stars(nodes: Array[Control], count: int) -> void:
	for n in nodes:
		n.scale = Vector2.ONE
	await get_tree().create_timer(0.45).timeout
	for i in count:
		if not is_instance_valid(nodes[i]):
			return
		var n := nodes[i]
		n.color = UI.VANG
		n.outline = UI.VANG_DAM
		n.pivot_offset = n.size / 2.0
		n.scale = Vector2.ZERO
		var t := create_tween()
		t.tween_property(n, "scale", Vector2.ONE * 1.25, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(n, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		game.sfx.play("star", 1.0 + i * 0.12)
		await get_tree().create_timer(0.24).timeout


## Pháo giấy màu rơi từ trên xuống khi thắng.
func _confetti() -> void:
	var vp := get_viewport_rect().size
	var fx := CPUParticles2D.new()
	fx.position = Vector2(vp.x / 2.0, -20)
	fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fx.emission_rect_extents = Vector2(vp.x / 2.0, 10)
	fx.amount = 90
	fx.one_shot = true
	fx.explosiveness = 0.7
	fx.lifetime = 2.6
	fx.direction = Vector2.DOWN
	fx.spread = 25
	fx.initial_velocity_min = 180
	fx.initial_velocity_max = 380
	fx.gravity = Vector2(0, 420)
	fx.angular_velocity_min = -540
	fx.angular_velocity_max = 540
	fx.scale_amount_min = 8
	fx.scale_amount_max = 15
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	g.colors = PackedColorArray([UI.VANG, UI.DO, UI.XANH, UI.XANH_LA, UI.TIM])
	fx.color_initial_ramp = g
	overlay.add_child(fx)
	fx.emitting = true


func hide_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null


# ---------- Menu chính ----------

func show_menu() -> void:
	hide_overlay()
	hide_menu()
	game.busy = false
	game.world.visible = false
	game.hud.visible = false
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	menu.add_child(UI.sky())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 30)
	col.custom_minimum_size.x = 600
	center.add_child(col)

	var title := UI.label(game.GAME_TITLE, 104, Color.WHITE, 28, UI.XANH_DAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var tag := UI.label("Ghép 3 xe cùng loại để dọn bãi", 26, UI.CHU)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tag)

	var count := 0
	while Board.load_level_data(count + 1) != null:
		count += 1
	var next := 1
	while next <= count and Progress.stars(next) > 0:
		next += 1
	if next > count:
		next = 1
	var play := UI.button("CHƠI MÀN %d" % next, "xanh_la", 48)
	play.custom_minimum_size = Vector2(0, 132)
	play.pressed.connect(func(): game.sfx.play("click"); game.load_level(next, true))
	col.add_child(play)

	var pick := UI.label("Chọn màn", 34, Color.WHITE, 12, UI.XANH_DAM)
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(pick)
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	col.add_child(grid)
	for i in range(1, count + 1):
		grid.add_child(_level_button(i))

	var sound := UI.button("", "trang", 30, "sound_off" if game.sfx.muted else "sound_on")
	sound.position = Vector2(get_viewport_rect().size.x - 124, 28)
	sound.size = Vector2(96, 96)
	sound.pressed.connect(func():
		game.sfx.muted = not game.sfx.muted
		Progress.set_muted(game.sfx.muted)
		game.sfx.play("click")
		sound.get_child(0).kind = "sound_off" if game.sfx.muted else "sound_on")
	menu.add_child(sound)

	var tune := UI.button("", "trang", 30, "music_off" if game.music.music_off else "music_on")
	tune.position = Vector2(get_viewport_rect().size.x - 236, 28)
	tune.size = Vector2(96, 96)
	tune.pressed.connect(func():
		game.music.music_off = not game.music.music_off
		Progress.set_music_off(game.music.music_off)
		game.sfx.play("click")
		tune.get_child(0).kind = "music_off" if game.music.music_off else "music_on")
	menu.add_child(tune)

	# Tiêu đề nhún nhẹ liên tục
	await get_tree().process_frame
	if not is_instance_valid(title):
		return
	title.pivot_offset = title.size / 2.0
	var bob := title.create_tween().set_loops()
	bob.tween_property(title, "scale", Vector2(1.04, 0.97), 0.7).set_trans(Tween.TRANS_SINE)
	bob.tween_property(title, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)


## Ô chọn màn: số màn to, 3 sao nhỏ phía dưới (sáng theo kỷ lục).
func _level_button(number: int) -> Button:
	var stars := Progress.stars(number)
	var b := UI.button(str(number), "vang" if stars > 0 else "xanh", 56)
	b.custom_minimum_size = Vector2(164, 164)
	var st: StyleBoxFlat = b.get_theme_stylebox("normal")
	st.content_margin_bottom = 64
	b.get_theme_stylebox("hover").content_margin_bottom = 64
	b.get_theme_stylebox("pressed").content_margin_bottom = 56
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -66
	row.offset_bottom = -20
	b.add_child(row)
	for i in 3:
		var on := i < stars
		var s := UI.icon("star", Color.WHITE if on else Color(1, 1, 1, 0.35), Color(0, 0, 0, 0.25) if on else Color.TRANSPARENT)
		s.custom_minimum_size = Vector2(40, 40)
		row.add_child(s)
	b.pressed.connect(func(): game.sfx.play("click"); game.load_level(number, true))
	return b


func hide_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
	if game.world:
		game.world.visible = true
	if game.hud:
		game.hud.visible = true
