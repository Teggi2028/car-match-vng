# Xe cứu thương kiểu Việt Nam: thân trắng, sọc đỏ, chữ thập đỏ, đèn ưu tiên xanh–đỏ, số 115.
# Kích thước gói gọn trong 1 ô: dài ~0.94, rộng ~0.52, cao ~0.6.
extends Node3D

const K := preload("res://scripts/models/model_kit.gd")

const TRANG := Color("#F4F1EA")
const DO := Color("#C8281E")
const KINH := Color("#22313F")
const XAM := Color("#4A4A4A")
const LOP := Color("#1E1E1E")
const BAC := Color("#B8B8B8")
const DEN_PHA := Color("#FFE9A8")
const DEN_DO := Color("#FF2A1F")
const DEN_XANH := Color("#2A6BFF")
const DEN_UT_DO := Color("#FF3322")  # đèn ưu tiên trên nóc, nhấp nháy (main.gd)


func _ready() -> void:
	var trang := K.mat(TRANG, false, 0.35)
	var do := K.mat(DO)
	var kinh := K.mat(KINH, false, 0.15)
	var xam := K.mat(XAM)

	# Bánh xe
	for z in [-0.28, 0.3]:
		for x in [-0.235, 0.235]:
			K.wheel(self, 0.095, 0.07, Vector3(x, 0.095, z), K.mat(LOP, false, 0.9), K.mat(BAC, false, 0.3))

	# Gầm xe
	K.box(self, Vector3(0.44, 0.06, 0.86), Vector3(0, 0.13, 0.02), xam)

	# Khoang bệnh nhân phía sau (khối cao)
	K.box(self, Vector3(0.5, 0.42, 0.62), Vector3(0, 0.37, 0.16), trang)
	# Cabin lái phía trước (thấp hơn) và nắp capo
	K.box(self, Vector3(0.5, 0.3, 0.2), Vector3(0, 0.31, -0.25), trang)
	K.box(self, Vector3(0.5, 0.18, 0.12), Vector3(0, 0.25, -0.41), trang)

	# Kính chắn gió nghiêng và kính cửa bên cabin
	K.box(self, Vector3(0.44, 0.17, 0.02), Vector3(0, 0.39, -0.355), kinh, Vector3(-35, 0, 0))
	for s in [-1, 1]:
		K.box(self, Vector3(0.01, 0.12, 0.13), Vector3(s * 0.251, 0.39, -0.25), kinh)
		# Kính nhỏ khoang sau
		K.box(self, Vector3(0.01, 0.1, 0.14), Vector3(s * 0.251, 0.48, 0.33), kinh)

	# Cản trước, cản sau
	K.box(self, Vector3(0.52, 0.05, 0.04), Vector3(0, 0.17, -0.47), xam)
	K.box(self, Vector3(0.52, 0.05, 0.04), Vector3(0, 0.17, 0.48), xam)
	# Đèn pha
	for s in [-1, 1]:
		K.box(self, Vector3(0.09, 0.04, 0.01), Vector3(s * 0.17, 0.27, -0.471), K.mat(DEN_PHA, true))
		K.box(self, Vector3(0.06, 0.06, 0.01), Vector3(s * 0.2, 0.27, 0.471), K.mat(DEN_DO, true))

	# Sọc đỏ chạy quanh thân
	K.box(self, Vector3(0.506, 0.045, 0.62), Vector3(0, 0.3, 0.16), do)
	K.box(self, Vector3(0.506, 0.045, 0.32), Vector3(0, 0.3, -0.31), do)

	# Chữ thập đỏ hai bên hông và trên nóc
	for s in [-1, 1]:
		K.box(self, Vector3(0.008, 0.15, 0.05), Vector3(s * 0.252, 0.44, 0.12), do)
		K.box(self, Vector3(0.008, 0.05, 0.15), Vector3(s * 0.252, 0.44, 0.12), do)
		K.text(self, "115", Vector3(s * 0.253, 0.235, 0.16), Vector3(s, 0, 0), DO, 0.0016)
	K.box(self, Vector3(0.24, 0.01, 0.08), Vector3(0, 0.585, 0.2), do)
	K.box(self, Vector3(0.08, 0.01, 0.24), Vector3(0, 0.585, 0.2), do)

	# Chữ CẤP CỨU phía sau xe
	K.text(self, "CẤP CỨU", Vector3(0, 0.44, 0.471), Vector3.BACK, DO, 0.0014)

	# Đèn ưu tiên trên nóc: nửa đỏ, nửa xanh
	K.box(self, Vector3(0.36, 0.02, 0.07), Vector3(0, 0.59, -0.09), xam)
	K.box(self, Vector3(0.16, 0.05, 0.06), Vector3(-0.09, 0.625, -0.09), K.mat(DEN_UT_DO, true))
	K.box(self, Vector3(0.16, 0.05, 0.06), Vector3(0.09, 0.625, -0.09), K.mat(DEN_XANH, true))
