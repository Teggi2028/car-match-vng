# Bộ hàm dựng model 3D từ khối cơ bản (hộp, trụ). Không dùng file model ngoài.
# Quy ước: 1 đơn vị = 1 ô lưới, đầu xe hướng về -Z, mặt đất ở y = 0.
class_name ModelKit
extends RefCounted

static var _mats := {}
static var _boxes := {}

const BEVEL_STEPS := 3  # số bước chia mỗi nửa cung bo (mỗi cạnh bo có 2*BEVEL_STEPS đoạn)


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


# Hộp bo tròn cạnh. Bán kính bo tự tính theo cạnh ngắn nhất; khối quá mỏng (kính, decal) giữ cạnh vuông.
static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot_deg := Vector3.ZERO, radius := -1.0) -> MeshInstance3D:
	var r := radius if radius >= 0.0 else minf(minf(size.x, minf(size.y, size.z)) * 0.34, 0.06)
	var mi := MeshInstance3D.new()
	mi.mesh = rounded_box_mesh(size, r)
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
	mesh.radial_segments = 24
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


# Trụ bất kỳ, mặc định đứng theo trục Y; xoay bằng rot_deg
static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, m: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func sphere(parent: Node3D, radius: float, pos: Vector3, m: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = 24
	mesh.rings = 12
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi


# Chữ dán lên thân xe. normal: hướng mặt chữ quay ra (ví dụ Vector3.RIGHT).
# Chữ dán trên nóc (normal = UP) thì đầu chữ quay về phía đầu xe.
static func text(parent: Node3D, s: String, pos: Vector3, normal: Vector3, color: Color, px := 0.0022, font_size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.pixel_size = px
	l.font_size = font_size
	l.outline_size = 0
	l.modulate = color
	l.double_sided = false
	l.position = pos
	var up := Vector3.FORWARD if absf(normal.y) > 0.9 else Vector3.UP
	l.basis = Basis.looking_at(-normal, up)
	parent.add_child(l)
	return l


## Lưới hộp bo tròn: mỗi mặt là lưới ô, điểm gần mép được đẩy lên cung tròn bán kính r.
## Lưới cùng kích thước dùng chung (cache).
static func rounded_box_mesh(size: Vector3, r: float) -> Mesh:
	if r < 0.006:
		var plain := BoxMesh.new()
		plain.size = size
		return plain
	r = minf(r, minf(size.x, minf(size.y, size.z)) * 0.5)
	# Khối nhỏ chỉ cần ít bước bo, nhìn vẫn tròn mà đỡ nặng
	var steps := 1 if r < 0.015 else (2 if r < 0.035 else BEVEL_STEPS)
	var key := "%.4f|%.4f|%.4f|%.4f" % [size.x, size.y, size.z, r]
	if _boxes.has(key):
		return _boxes[key]
	var half := size / 2.0
	var inner := half - Vector3(r, r, r)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	# (trục pháp tuyến, trục u, trục v) sao cho u × v = pháp tuyến
	for axes in [[0, 1, 2], [1, 2, 0], [2, 0, 1]]:
		var a: int = axes[0]
		var b: int = axes[1]
		var c: int = axes[2]
		var us := _bevel_coords(half[b], r, steps)
		var vs := _bevel_coords(half[c], r, steps)
		for sg in [1.0, -1.0]:
			var base := verts.size()
			for v in vs:
				for u in us:
					var p := Vector3.ZERO
					p[a] = half[a] * sg
					p[b] = u
					p[c] = v
					var q := p.clamp(-inner, inner)
					var n := (p - q).normalized()
					verts.append(q + n * r)
					normals.append(n)
			var nu := us.size()
			for j in vs.size() - 1:
				for i in nu - 1:
					var i00 := base + j * nu + i
					var i10 := i00 + 1
					var i01 := i00 + nu
					var i11 := i01 + 1
					if sg > 0:
						indices.append_array([i00, i11, i10, i00, i01, i11])
					else:
						indices.append_array([i00, i10, i11, i00, i11, i01])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_boxes[key] = mesh
	return mesh


# Tọa độ lưới dọc một trục của mặt: dày ở hai mép (vùng bo), một ô lớn ở giữa.
static func _bevel_coords(h: float, r: float, steps: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in range(steps, -1, -1):
		out.append(-(h - r) - r * tan(PI / 4.0 * k / steps))
	for k in steps + 1:
		out.append((h - r) + r * tan(PI / 4.0 * k / steps))
	return out


## Gộp mọi khối con thành ít lưới nhất để giảm số lệnh vẽ (mỗi xe từ ~50 khối còn 3–5 lớp).
## Màu từng khối ghi vào màu đỉnh (vertex color) nên nhiều màu dùng chung một chất liệu;
## chỉ tách theo độ bóng (3 mức) và đèn tự sáng. Chất liệu có meta "keep" (đèn ưu tiên nhấp nháy,
## mặt bãi đổi màu) giữ nguyên lớp riêng. Chữ Label3D giữ nguyên.
## cache_key: lưới gộp xong được nhớ theo khóa này, lần sau dựng lại cùng loại xe thì dùng luôn.
static func bake(root: Node3D, cache_key := "") -> void:
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	var cached: ArrayMesh = _baked.get(cache_key) if cache_key != "" else null
	if cached == null:
		cached = _bake_mesh(root, meshes)
		if cache_key != "":
			_baked[cache_key] = cached
	for mi in meshes:
		mi.get_parent().remove_child(mi)
		mi.free()
	var out := MeshInstance3D.new()
	out.mesh = cached
	root.add_child(out)


static var _baked := {}
static var _vc_mats := {}


## Chất liệu dùng màu đỉnh: bucket = 0/1/2 theo độ bóng, 3 = đèn tự sáng (không chịu bóng tối).
static func _vc_mat(bucket: int) -> StandardMaterial3D:
	if _vc_mats.has(bucket):
		return _vc_mats[bucket]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = [0.28, 0.55, 0.85, 1.0][bucket]
	if bucket == 3:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vc_mats[bucket] = m
	return m


static func _bucket_of(m: Material) -> Variant:
	if m.has_meta("keep") or not m is StandardMaterial3D:
		return m
	var sm := m as StandardMaterial3D
	if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.albedo_texture != null:
		return m
	if sm.emission_enabled:
		return 3
	return 0 if sm.roughness < 0.4 else (1 if sm.roughness < 0.7 else 2)


static func _bake_mesh(root: Node3D, meshes: Array[Node]) -> ArrayMesh:
	var groups := {}  # bucket (int) hoặc Material -> [verts, normals, colors, indices]
	var order: Array = []
	for mi: MeshInstance3D in meshes:
		var m: Material = mi.material_override
		var xf: Transform3D = mi.transform
		var n: Node = mi.get_parent()
		while n != root:
			xf = n.transform * xf
			n = n.get_parent()
		var key: Variant = _bucket_of(m)
		if not groups.has(key):
			groups[key] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
			order.append(key)
		var g: Array = groups[key]
		var color: Color = (m as StandardMaterial3D).albedo_color if m is StandardMaterial3D else Color.WHITE
		var nbasis := xf.basis.inverse().transposed()
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var base: int = g[0].size()
			for k in v.size():
				g[0].append(xf * v[k])
				g[1].append((nbasis * nr[k]).normalized())
				g[2].append(color)
			if idx.is_empty():
				for k in v.size():
					g[3].append(base + k)
			else:
				for k in idx:
					g[3].append(base + k)
	var mesh := ArrayMesh.new()
	for key in order:
		var g: Array = groups[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g[0]
		arrays[Mesh.ARRAY_NORMAL] = g[1]
		arrays[Mesh.ARRAY_COLOR] = g[2]
		arrays[Mesh.ARRAY_INDEX] = g[3]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat: Material = _vc_mat(key) if key is int else key
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh
