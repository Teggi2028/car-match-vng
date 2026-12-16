# Xe tuần tra cảnh sát giao thông: sedan thân trắng, sọc xanh, chữ CSGT, đèn ưu tiên đỏ–xanh, số 113.
extends Node3D

const K := preload("res://scripts/models/model_kit.gd")

const TRANG := Color("#F4F1EA")
const XANH := Color("#1F4FA0")
const VANG := Color("#E0B43C")
const KINH := Color("#22313F")
const XAM := Color("#4A4A4A")
const BAC := Color("#C9C9C9")
const LOP := Color("#1E1E1E")
const DEN_PHA := Color("#FFE9A8")
const DEN_DO := Color("#FF2A1F")
const DEN_XANH := Color("#2A6BFF")
const DEN_UT_DO := Color("#FF3322")  # đèn ưu tiên trên nóc, nhấp nháy (main.gd)


func _ready() -> void:
	var trang := K.mat(TRANG, false, 0.3)
	var xanh := K.mat(XANH, false, 0.35)
	var kinh := K.mat(KINH, false, 0.15)
	var xam := K.mat(XAM)

	for z in [-0.28, 0.28]:
		for x in [-0.225, 0.225]:
			K.wheel(self, 0.09, 0.07, Vector3(x, 0.09, z), K.mat(LOP, false, 0.9), K.mat(BAC, false, 0.25))

	# Thân dưới, khoang kính, mui
	K.box(self, Vector3(0.48, 0.16, 0.92), Vector3(0, 0.2, 0.0), trang)
	K.box(self, Vector3(0.42, 0.14, 0.46), Vector3(0, 0.35, 0.04), kinh)
	K.box(self, Vector3(0.43, 0.03, 0.38), Vector3(0, 0.435, 0.05), trang)
	# Cột kính trắng để thân xe liền mạch
	for s in [-1, 1]:
		K.box(self, Vector3(0.02, 0.14, 0.03), Vector3(s * 0.205, 0.35, 0.05), trang)
	# Nắp capo xanh để nhìn từ trên xuống dễ nhận ra
	K.box(self, Vector3(0.481, 0.01, 0.2), Vector3(0, 0.285, -0.35), xanh)

	# Sọc xanh và sọc vàng mảnh hai bên, chữ CSGT trên cửa
	K.box(self, Vector3(0.486, 0.05, 0.92), Vector3(0, 0.2, 0.0), xanh)
	K.box(self, Vector3(0.486, 0.012, 0.92), Vector3(0, 0.233, 0.0), K.mat(VANG))
	for s in [-1, 1]:
		K.text(self, "CSGT", Vector3(s * 0.244, 0.258, 0.02), Vector3(s, 0, 0), XANH, 0.0011)
		K.box(self, Vector3(0.08, 0.035, 0.01), Vector3(s * 0.16, 0.23, -0.461), K.mat(DEN_PHA, true))
		K.box(self, Vector3(0.08, 0.035, 0.01), Vector3(s * 0.16, 0.23, 0.461), K.mat(DEN_DO, true))
	K.box(self, Vector3(0.5, 0.05, 0.04), Vector3(0, 0.14, -0.47), xam)
	K.box(self, Vector3(0.5, 0.05, 0.04), Vector3(0, 0.14, 0.47), xam)

	# Đèn ưu tiên dài trên mui và số 113
	K.box(self, Vector3(0.38, 0.02, 0.08), Vector3(0, 0.46, -0.03), xam)
	K.box(self, Vector3(0.17, 0.05, 0.07), Vector3(-0.095, 0.495, -0.03), K.mat(DEN_UT_DO, true))
	K.box(self, Vector3(0.17, 0.05, 0.07), Vector3(0.095, 0.495, -0.03), K.mat(DEN_XANH, true))
	K.text(self, "113", Vector3(0, 0.452, 0.13), Vector3.UP, XANH, 0.0018)
