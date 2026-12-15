# Mây trắng trôi chậm trên nền trời, vẽ bằng các hình tròn chồng nhau (không dùng ảnh).
extends Control

const SPEED := 14.0  # điểm ảnh mỗi giây

var _clouds: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 7:
		_clouds.append({"x": rng.randf(), "y": rng.randf_range(0.04, 0.95), "s": rng.randf_range(0.6, 1.25), "v": rng.randf_range(0.6, 1.4)})


func _process(delta: float) -> void:
	for c in _clouds:
		c.x += SPEED * c.v * delta / maxf(size.x, 1.0)
		if c.x > 1.25:
			c.x = -0.25
	queue_redraw()


func _draw() -> void:
	for c in _clouds:
		var p := Vector2(c.x * size.x, c.y * size.y)
		var s: float = c.s * 46.0
		var col := Color(1, 1, 1, 0.75)
		for b in [[Vector2(-1.3, 0.25), 0.75], [Vector2(-0.45, -0.25), 1.0], [Vector2(0.55, -0.05), 0.85], [Vector2(1.35, 0.3), 0.6]]:
			draw_circle(p + b[0] * s, b[1] * s, col)
		draw_rect(Rect2(p + Vector2(-1.3, 0.2) * s, Vector2(2.65, 0.75) * s), col)
