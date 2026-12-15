# Bộ giao diện kiểu game casual: màu tươi, nút dày có gờ dưới, chữ đậm viền.
# Không dùng file ảnh hay font ngoài: font mặc định của Godot được làm đậm bằng FontVariation.
extends RefCounted

const ICON := preload("res://scripts/ui/icon.gd")

# Bảng màu
const TROI := Color("#5EC8F2")        # nền trời
const TROI_NHAT := Color("#C9F0FF")
const CHU := Color("#24324A")         # chữ chính trên nền sáng
const CHU_PHU := Color("#5B6B85")
const VIEN_CHU := Color("#1B2A44")    # viền chữ trắng
const THE := Color("#FFFFFF")         # mặt bảng
const THE_NHAT := Color("#EEF4FA")
const VIEN_THE := Color("#D5E2EF")
const VANG := Color("#FFC531")
const VANG_DAM := Color("#E08A00")
const XANH_LA := Color("#5BCB4A")
const XANH_LA_DAM := Color("#2F8F2A")
const XANH := Color("#3FA9F5")
const XANH_DAM := Color("#1F6FB5")
const DO := Color("#F2554B")
const DO_DAM := Color("#B52A22")
const TIM := Color("#8C6BEA")
const TIM_DAM := Color("#5A3FB0")
const XAM := Color("#B9C4D2")
const XAM_DAM := Color("#8090A6")

# Cặp màu mặt/gờ cho nút
const NUT := {
	"vang": [VANG, VANG_DAM],
	"xanh_la": [XANH_LA, XANH_LA_DAM],
	"xanh": [XANH, XANH_DAM],
	"do": [DO, DO_DAM],
	"tim": [TIM, TIM_DAM],
	"xam": [XAM, XAM_DAM],
	"trang": [THE, VIEN_THE],
}

static var _font: Font


static func font() -> Font:
	if _font == null:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 0.9
		_font = f
	return _font


static func style(bg: Color, radius: int, bottom := 0, edge := Color.TRANSPARENT, pad := 0, border := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = edge
	s.set_border_width_all(border)
	s.border_width_bottom = bottom + border
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


## Chữ đậm có viền. outline = 0 thì không viền.
static func label(text: String, size: int, color := Color.WHITE, outline := 0, outline_color := VIEN_CHU) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Nút dày: mặt màu, gờ dưới màu đậm; bấm xuống thì gờ thấp lại và chữ lún theo.
## icon: tên icon trong icon.gd (để trống nếu chỉ có chữ).
static func button(text: String, kind := "vang", font_size := 34, icon := "") -> Button:
	var face: Color = NUT[kind][0]
	var edge: Color = NUT[kind][1]
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", font_size)
	var text_color := CHU if kind == "trang" else Color.WHITE
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, text_color)
	if kind != "trang":
		b.add_theme_constant_override("outline_size", 8)
		b.add_theme_color_override("font_outline_color", edge.darkened(0.25))
	var normal := style(face, 26, 10, edge, 18)
	normal.content_margin_bottom = 26
	var hover := style(face.lightened(0.08), 26, 10, edge, 18)
	hover.content_margin_bottom = 26
	var pressed := style(face.darkened(0.04), 26, 4, edge, 18)
	pressed.content_margin_top = 24
	pressed.content_margin_bottom = 20
	pressed.expand_margin_top = -6
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", style(XAM, 26, 10, XAM_DAM, 18))
	if icon != "":
		var ic: Control = ICON.new()
		ic.kind = icon
		ic.color = text_color
		ic.outline = edge.darkened(0.25) if kind != "trang" else Color.TRANSPARENT
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_bottom = -8  # canh giữa mặt nút, không tính gờ
		b.add_child(ic)
		b.button_down.connect(func(): ic.offset_top = 6; ic.offset_bottom = -2)
		b.button_up.connect(func(): ic.offset_top = 0; ic.offset_bottom = -8)
	b.pivot_offset = Vector2.ZERO
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.pressed.connect(func(): pop(b, 1.06))
	return b


## Nảy nhẹ một control (to lên rồi về).
static func pop(c: Control, amount := 1.12, time := 0.18) -> void:
	c.pivot_offset = c.size / 2.0
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2.ONE * amount, time * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "scale", Vector2.ONE, time * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func icon(kind: String, color := Color.WHITE, outline := Color.TRANSPARENT) -> Control:
	var ic: Control = ICON.new()
	ic.kind = kind
	ic.color = color
	ic.outline = outline
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic


## Nền trời chuyển màu dọc (tạo ảnh gradient bằng code).
static func sky() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, TROI)
	g.set_color(1, TROI_NHAT)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 256
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
