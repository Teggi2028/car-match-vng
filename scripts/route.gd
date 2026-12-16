extends RefCounted
## Hình học đường xe chạy: bo góc lộ trình, đặt xe theo quãng đường, góc quay đầu xe. Không phụ thuộc cảnh.


## Bỏ điểm trùng/thẳng hàng, bo các góc gấp thành cung (Bezier bậc 2) cho xe ôm cua.
static func smooth_path(raw: Array[Vector3], corner_r: float) -> PackedVector3Array:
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
		var r := minf(corner_r, minf(cur.distance_to(prev), cur.distance_to(next)) * 0.5)
		var a := cur + (prev - cur).normalized() * r
		var b := cur + (next - cur).normalized() * r
		for k in 9:
			var f := k / 8.0
			out.append(a.lerp(cur, f).lerp(cur.lerp(b, f), f))
	out.append(clean[clean.size() - 1])
	return out


## Đặt xe tại quãng đường s trên path, đầu xe xoay theo hướng đi (nội suy mượt giữa các đoạn).
static func place_on_path(car: Node3D, path: PackedVector3Array, lengths: PackedFloat32Array, s: float) -> void:
	var i := 0
	while i < path.size() - 2 and lengths[i + 1] < s:
		i += 1
	var seg := maxf(lengths[i + 1] - lengths[i], 0.0001)
	var f := clampf((s - lengths[i]) / seg, 0.0, 1.0)
	car.position = path[i].lerp(path[i + 1], f)
	var h1 := heading_of(path[i + 1] - path[i])
	var h2 := h1
	if i + 2 < path.size():
		h2 = heading_of(path[i + 2] - path[i + 1])
	# Đổi hướng dần từ giữa đoạn này sang giữa đoạn kế
	var target := lerp_angle(h1, h2, f - 0.5)
	if f < 0.5:
		target = lerp_angle(heading_of(path[i] - path[i - 1]), h1, 0.5 + f) if i > 0 else h1
	car.rotation.y += wrapf(target - car.rotation.y, -PI, PI)


static func heading_of(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


static func dashes(from: float, to: float) -> Array[float]:
	var out: Array[float] = []
	var z := from
	while z <= to:
		out.append(z)
		z += 0.5
	return out
