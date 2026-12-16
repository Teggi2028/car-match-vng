# Icon vẽ bằng code (không dùng file ảnh). kind: home, restart, star, lock, check, sound_on, sound_off, music_on, music_off, play, car.
# Vẽ trong ô vuông lớn nhất nằm giữa control.
extends Control

var kind := "star":
	set(v):
		kind = v
		queue_redraw()
var color := Color.WHITE:
	set(v):
		color = v
		queue_redraw()
var outline := Color.TRANSPARENT  # viền tối quanh icon cho nổi trên nút
var fill := 1.0  # sao: 1 = sáng, 0 = sao rỗng


func _draw() -> void:
	var s := minf(size.x, size.y) * 0.62
	var c := size / 2.0
	if kind == "star":
		s = minf(size.x, size.y)
	if outline.a > 0:
		_shape(c + Vector2(0, 3), s, outline, s * 0.16)
	_shape(c, s, color, s * 0.11)


func _shape(c: Vector2, s: float, col: Color, w: float) -> void:
	var u := s / 2.0
	match kind:
		"home":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u), c + Vector2(u, -0.05 * u), c + Vector2(-u, -0.05 * u)]), col)
			draw_rect(Rect2(c + Vector2(-0.72 * u, -0.1 * u), Vector2(1.44 * u, 1.0 * u)), col)
		"restart":
			_arc(c, u * 0.72, deg_to_rad(-60), deg_to_rad(230), col, w)
			var tip := c + Vector2.from_angle(deg_to_rad(-60)) * u * 0.72
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-0.05, -0.45) * u, tip + Vector2(0.45, 0.2) * u, tip + Vector2(-0.4, 0.25) * u]), col)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var r := u * (0.95 if i % 2 == 0 else 0.42)
				pts.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * r)
			draw_colored_polygon(pts, col)
		"lock":
			_arc(c + Vector2(0, -0.15 * u), u * 0.42, PI, TAU, col, w)
			draw_line(c + Vector2(-0.42, -0.15) * u, c + Vector2(-0.42, 0.1) * u, col, w)
			draw_line(c + Vector2(0.42, -0.15) * u, c + Vector2(0.42, 0.1) * u, col, w)
			draw_rect(Rect2(c + Vector2(-0.7, 0.05) * u, Vector2(1.4, 0.95) * u), col)
		"check":
			draw_polyline(PackedVector2Array([c + Vector2(-0.7, 0.0) * u, c + Vector2(-0.2, 0.5) * u, c + Vector2(0.75, -0.55) * u]), col, w * 1.3, true)
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.5, -0.75) * u, c + Vector2(0.8, 0) * u, c + Vector2(-0.5, 0.75) * u]), col)
		"sound_on", "sound_off":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, -0.3) * u, c + Vector2(-0.5, -0.3) * u, c + Vector2(0.05, -0.8) * u,
					c + Vector2(0.05, 0.8) * u, c + Vector2(-0.5, 0.3) * u, c + Vector2(-0.9, 0.3) * u]), col)
			if kind == "sound_on":
				_arc(c + Vector2(0.05, 0) * u, u * 0.45, -PI / 3.5, PI / 3.5, col, w * 0.8)
				_arc(c + Vector2(0.05, 0) * u, u * 0.82, -PI / 3.5, PI / 3.5, col, w * 0.8)
			else:
				draw_line(c + Vector2(0.35, -0.35) * u, c + Vector2(0.95, 0.35) * u, col, w * 0.9)
				draw_line(c + Vector2(0.35, 0.35) * u, c + Vector2(0.95, -0.35) * u, col, w * 0.9)
		"music_on", "music_off":
			# Nốt nhạc đôi
			draw_circle(c + Vector2(-0.45, 0.55) * u, 0.26 * u, col)
			draw_circle(c + Vector2(0.55, 0.4) * u, 0.26 * u, col)
			draw_line(c + Vector2(-0.22, 0.55) * u, c + Vector2(-0.22, -0.7) * u, col, w * 0.8)
			draw_line(c + Vector2(0.78, 0.4) * u, c + Vector2(0.78, -0.85) * u, col, w * 0.8)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.26, -0.7) * u, c + Vector2(0.82, -0.85) * u,
					c + Vector2(0.82, -0.6) * u, c + Vector2(-0.26, -0.45) * u]), col)
			if kind == "music_off":
				draw_line(c + Vector2(-0.9, -0.9) * u, c + Vector2(0.9, 0.9) * u, Color(0.85, 0.2, 0.15), w * 0.9)
		"car":
			draw_rect(Rect2(c + Vector2(-0.95, -0.1) * u, Vector2(1.9, 0.6) * u), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.55, -0.1) * u, c + Vector2(-0.3, -0.6) * u,
					c + Vector2(0.4, -0.6) * u, c + Vector2(0.65, -0.1) * u]), col)
			draw_circle(c + Vector2(-0.5, 0.55) * u, 0.24 * u, col)
			draw_circle(c + Vector2(0.5, 0.55) * u, 0.24 * u, col)


func _arc(c: Vector2, r: float, a0: float, a1: float, col: Color, w: float) -> void:
	draw_arc(c, r, a0, a1, 24, col, w, true)
