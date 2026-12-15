# Bộ hàm dựng model 3D từ khối cơ bản (hộp, trụ). Không dùng file model ngoài.
# Quy ước: 1 đơn vị = 1 ô lưới, đầu xe hướng về -Z, mặt đất ở y = 0.
class_name ModelKit
extends RefCounted

static var _mats := {}


# Vật liệu dùng chung theo màu (mỗi màu chỉ tạo một lần)
static func mat(color: Color, glow := false, rough := 0.55) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), glow, rough]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.5
	_mats[key] = m
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


# Trụ nằm ngang, trục theo X (dùng cho bánh xe)
static func wheel(parent: Node3D, radius: float, width: float, pos: Vector3, tire: Material, rim: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 16
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = tire
	mi.position = pos
	mi.rotation_degrees = Vector3(0, 0, 90)
	parent.add_child(mi)
	# La-zăng: trụ nhỏ hơn, nhô ra một chút
	var hub := CylinderMesh.new()
	hub.top_radius = radius * 0.5
	hub.bottom_radius = radius * 0.5
	hub.height = width + 0.01
	hub.radial_segments = 12
	var hi := MeshInstance3D.new()
	hi.mesh = hub
	hi.material_override = rim
	hi.position = pos
	hi.rotation_degrees = Vector3(0, 0, 90)
	parent.add_child(hi)


# Chữ dán lên thân xe. normal: hướng mặt chữ quay ra (ví dụ Vector3.RIGHT)
static func text(parent: Node3D, s: String, pos: Vector3, normal: Vector3, color: Color, px := 0.0022, font_size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.pixel_size = px
	l.font_size = font_size
	l.outline_size = 0
	l.modulate = color
	l.double_sided = false
	l.position = pos
	l.basis = Basis.looking_at(-normal, Vector3.UP)
	parent.add_child(l)
	return l
