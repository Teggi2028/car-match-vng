# Xe cứu hỏa: thân đỏ, cabin phía trước, cửa cuốn hai bên, thang trên nóc, số 114.
extends Node3D

const K := preload("res://scripts/models/model_kit.gd")

const DO := Color("#C4302A")
const TRANG := Color("#F4F1EA")
const KINH := Color("#22313F")
const XAM := Color("#4A4A4A")
const BAC := Color("#C9C9C9")
const LOP := Color("#1E1E1E")
const DEN_PHA := Color("#FFE9A8")
const DEN_DO := Color("#FF2A1F")
const DEN_XANH := Color("#2A6BFF")
const DEN_UT_DO := Color("#FF3322")  # đèn ưu tiên trên nóc, nhấp nháy (main.gd)


func _ready() -> void:
	var do := K.mat(DO, false, 0.35)
	var trang := K.mat(TRANG)
	var kinh := K.mat(KINH, false, 0.15)
	var xam := K.mat(XAM)
	var bac := K.mat(BAC, false, 0.25)

	for z in [-0.3, 0.17, 0.35]:
		for x in [-0.235, 0.235]:
			K.wheel(self, 0.09, 0.07, Vector3(x, 0.09, z), K.mat(LOP, false, 0.9), bac)
	K.box(self, Vector3(0.44, 0.06, 0.9), Vector3(0, 0.13, 0.02), xam)              # gầm

	# Cabin
	K.box(self, Vector3(0.5, 0.34, 0.24), Vector3(0, 0.33, -0.34), do)
	K.box(self, Vector3(0.44, 0.13, 0.01), Vector3(0, 0.41, -0.461), kinh)           # kính trước
	K.box(self, Vector3(0.3, 0.06, 0.01), Vector3(0, 0.25, -0.461), xam)             # lưới tản nhiệt
	for s in [-1, 1]:
		K.box(self, Vector3(0.01, 0.11, 0.15), Vector3(s * 0.251, 0.41, -0.36), kinh)
		K.text(self, "114", Vector3(s * 0.252, 0.27, -0.34), Vector3(s, 0, 0), TRANG, 0.0015)
		K.box(self, Vector3(0.07, 0.04, 0.01), Vector3(s * 0.17, 0.25, -0.461), K.mat(DEN_PHA, true))
		K.box(self, Vector3(0.05, 0.05, 0.01), Vector3(s * 0.2, 0.27, 0.471), K.mat(DEN_DO, true))
	K.box(self, Vector3(0.52, 0.05, 0.04), Vector3(0, 0.17, -0.47), xam)              # cản trước

	# Thùng chứa phía sau
	K.box(self, Vector3(0.5, 0.36, 0.7), Vector3(0, 0.34, 0.12), do)
	K.box(self, Vector3(0.506, 0.03, 0.94), Vector3(0, 0.2, 0.0), trang)             # sọc trắng
	# Cửa cuốn bạc hai bên, có vạch ngang
	for s in [-1, 1]:
		for z in [-0.09, 0.12, 0.33]:
			K.box(self, Vector3(0.006, 0.22, 0.18), Vector3(s * 0.252, 0.35, z), bac)
			for i in 4:
				K.box(self, Vector3(0.008, 0.008, 0.18), Vector3(s * 0.252, 0.27 + i * 0.05, z), xam)
	K.box(self, Vector3(0.36, 0.26, 0.01), Vector3(0, 0.35, 0.471), bac)             # cửa sau
	K.box(self, Vector3(0.52, 0.05, 0.04), Vector3(0, 0.17, 0.48), xam)               # cản sau

	# Thang trên nóc: hai thanh dọc và các bậc ngang
	for s in [-1, 1]:
		K.box(self, Vector3(0.03, 0.03, 0.86), Vector3(s * 0.12, 0.565, 0.03), bac)
		for z in [-0.3, 0.0, 0.35]:
			K.box(self, Vector3(0.02, 0.04, 0.02), Vector3(s * 0.12, 0.535, z), xam)
	for i in 11:
		K.box(self, Vector3(0.24, 0.015, 0.02), Vector3(0, 0.565, -0.37 + i * 0.08), bac)

	# Đèn ưu tiên trên nóc cabin
	K.box(self, Vector3(0.3, 0.02, 0.06), Vector3(0, 0.51, -0.42), xam)
	K.box(self, Vector3(0.13, 0.045, 0.05), Vector3(-0.075, 0.54, -0.42), K.mat(DEN_UT_DO, true))
	K.box(self, Vector3(0.13, 0.045, 0.05), Vector3(0.075, 0.54, -0.42), K.mat(DEN_XANH, true))
