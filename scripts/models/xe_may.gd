# Xe máy có người lái, 3 kiểu: tay ga, côn tay, xe số.
# Dáng xe lấy cảm hứng từ các dòng xe phổ biến ở Việt Nam, không ghi tên hãng.
# mau: màu sơn chính của xe (cũng là màu mũ bảo hiểm, để nhìn từ trên xuống vẫn rõ màu).
extends Node3D

const K := preload("res://scripts/models/model_kit.gd")

enum Kieu { TAY_GA, CON_TAY, XE_SO }

var kieu := Kieu.TAY_GA
var mau := Color("#7D4E8A")
var co_nguoi := true

const DEN := Color("#1E1E1E")
const XAM := Color("#555555")
const BAC := Color("#C9C9C9")
const DA := Color("#E2B48C")
const QUAN := Color("#3A4250")
const KINH := Color("#22313F")
const DEN_PHA := Color("#FFE9A8")
const DEN_HAU := Color("#FF2A1F")


func _ready() -> void:
	var son := K.mat(mau, false, 0.3)
	var den := K.mat(DEN, false, 0.8)
	var xam := K.mat(XAM)
	var bac := K.mat(BAC, false, 0.25)

	# Bánh xe: xe côn tay bánh to và bè hơn
	var r := 0.12 if kieu == Kieu.CON_TAY else 0.11
	var w := 0.075 if kieu == Kieu.CON_TAY else 0.06
	K.wheel(self, r, w, Vector3(0, r, -0.3), den, bac)
	K.wheel(self, r, w, Vector3(0, r, 0.3), den, bac)

	# Phuộc trước nghiêng và ghi đông
	K.box(self, Vector3(0.05, 0.38, 0.04), Vector3(0, 0.3, -0.255), bac, Vector3(15, 0, 0))
	K.box(self, Vector3(0.38, 0.03, 0.035), Vector3(0, 0.49, -0.2), den)
	for s in [-1, 1]:
		# Gương chiếu hậu
		K.box(self, Vector3(0.01, 0.08, 0.01), Vector3(s * 0.12, 0.54, -0.2), den)
		K.box(self, Vector3(0.06, 0.035, 0.015), Vector3(s * 0.13, 0.585, -0.2), den)

	match kieu:
		Kieu.TAY_GA:
			_tay_ga(son, den, xam, bac)
		Kieu.CON_TAY:
			_con_tay(son, den, xam, bac)
		Kieu.XE_SO:
			_xe_so(son, den, xam, bac)

	if co_nguoi:
		_nguoi_lai(kieu == Kieu.CON_TAY)
	scale *= 1.1  # xe máy nhỏ, phóng to một chút cho dễ nhìn


# Tay ga: sàn để chân phẳng, yếm trước che chân, đuôi tròn trịa
func _tay_ga(son: Material, den: Material, xam: Material, bac: Material) -> void:
	K.box(self, Vector3(0.17, 0.04, 0.28), Vector3(0, 0.15, -0.02), son)          # sàn để chân
	K.box(self, Vector3(0.2, 0.32, 0.05), Vector3(0, 0.3, -0.19), son, Vector3(15, 0, 0))  # yếm
	K.box(self, Vector3(0.15, 0.1, 0.1), Vector3(0, 0.47, -0.23), son)            # đầu đèn
	K.box(self, Vector3(0.1, 0.04, 0.01), Vector3(0, 0.47, -0.281), K.mat(DEN_PHA, true))
	K.box(self, Vector3(0.12, 0.04, 0.14), Vector3(0, 0.25, -0.3), son)           # chắn bùn trước
	K.box(self, Vector3(0.2, 0.17, 0.36), Vector3(0, 0.27, 0.19), son)            # thân sau
	K.box(self, Vector3(0.12, 0.12, 0.2), Vector3(0.07, 0.17, 0.26), xam)        # máy
	K.box(self, Vector3(0.17, 0.05, 0.32), Vector3(0, 0.38, 0.15), den)           # yên
	K.box(self, Vector3(0.12, 0.04, 0.01), Vector3(0, 0.3, 0.371), K.mat(DEN_HAU, true))
	K.box(self, Vector3(0.14, 0.025, 0.06), Vector3(0, 0.37, 0.34), bac)          # tay dắt sau


# Côn tay: bình xăng to, đầu đèn nhọn có kính chắn gió, đuôi vểnh, ống xả bên hông
func _con_tay(son: Material, den: Material, xam: Material, bac: Material) -> void:
	K.box(self, Vector3(0.15, 0.17, 0.22), Vector3(0, 0.22, 0.0), xam)            # máy
	K.box(self, Vector3(0.21, 0.13, 0.22), Vector3(0, 0.38, -0.09), son)          # bình xăng
	K.box(self, Vector3(0.19, 0.15, 0.09), Vector3(0, 0.44, -0.24), son, Vector3(-30, 0, 0))  # đầu đèn
	K.box(self, Vector3(0.13, 0.08, 0.02), Vector3(0, 0.53, -0.22), K.mat(KINH, false, 0.1), Vector3(-45, 0, 0))
	K.box(self, Vector3(0.12, 0.03, 0.01), Vector3(0, 0.42, -0.29), K.mat(DEN_PHA, true))
	K.box(self, Vector3(0.11, 0.03, 0.14), Vector3(0, 0.27, -0.31), son)          # chắn bùn trước
	for s in [-1, 1]:
		K.box(self, Vector3(0.01, 0.12, 0.18), Vector3(s * 0.105, 0.3, -0.08), son)  # ốp sườn
	K.box(self, Vector3(0.14, 0.05, 0.16), Vector3(0, 0.4, 0.1), den)             # yên
	K.box(self, Vector3(0.14, 0.08, 0.22), Vector3(0, 0.4, 0.27), son, Vector3(-12, 0, 0))  # đuôi vểnh
	K.box(self, Vector3(0.08, 0.03, 0.01), Vector3(0, 0.43, 0.385), K.mat(DEN_HAU, true))
	K.cyl(self, 0.03, 0.26, Vector3(0.11, 0.2, 0.2), bac, Vector3(80, 0, 0))     # ống xả


# Xe số: khung xương lộ, ốp thân mảnh, yên dài, baga chở hàng phía sau
func _xe_so(son: Material, den: Material, xam: Material, bac: Material) -> void:
	K.box(self, Vector3(0.12, 0.12, 0.2), Vector3(0, 0.18, -0.02), xam)           # máy
	K.box(self, Vector3(0.13, 0.26, 0.06), Vector3(0, 0.3, -0.17), son, Vector3(25, 0, 0))   # ốp đầu
	K.box(self, Vector3(0.06, 0.05, 0.22), Vector3(0, 0.3, -0.03), son)           # xương giữa
	K.box(self, Vector3(0.15, 0.09, 0.09), Vector3(0, 0.47, -0.22), bac)          # đèn pha mạ
	K.box(self, Vector3(0.1, 0.04, 0.01), Vector3(0, 0.47, -0.266), K.mat(DEN_PHA, true))
	K.box(self, Vector3(0.11, 0.035, 0.16), Vector3(0, 0.25, -0.31), son)         # chắn bùn trước
	K.box(self, Vector3(0.18, 0.13, 0.3), Vector3(0, 0.29, 0.17), son)            # thân sau
	K.box(self, Vector3(0.15, 0.05, 0.36), Vector3(0, 0.38, 0.12), den)           # yên dài
	K.cyl(self, 0.025, 0.24, Vector3(0.1, 0.17, 0.22), bac, Vector3(85, 0, 0))   # ống xả
	# Baga sau: khung bạc có thanh ngang
	K.box(self, Vector3(0.16, 0.015, 0.12), Vector3(0, 0.37, 0.36), bac)
	for i in 3:
		K.box(self, Vector3(0.012, 0.02, 0.12), Vector3(-0.06 + i * 0.06, 0.385, 0.36), bac)
	K.box(self, Vector3(0.11, 0.035, 0.01), Vector3(0, 0.33, 0.33), K.mat(DEN_HAU, true))


# Người lái ngồi trên yên, đội mũ bảo hiểm cùng màu xe
func _nguoi_lai(cui: bool) -> void:
	var nghieng := -35.0 if cui else -12.0
	var ao := K.mat(mau.lightened(0.12))  # áo chống nắng cùng tông màu xe
	var quan := K.mat(QUAN)
	var da := K.mat(DA)
	var z_vai := -0.02 if cui else 0.04
	K.box(self, Vector3(0.2, 0.24, 0.12), Vector3(0, 0.52, 0.09 + z_vai * 0.5), ao, Vector3(nghieng, 0, 0))  # thân
	K.sphere(self, 0.07, Vector3(0, 0.69, z_vai), da)                              # đầu
	K.sphere(self, 0.085, Vector3(0, 0.71, z_vai + 0.01), K.mat(mau, false, 0.25), Vector3(1, 0.9, 1.1))  # mũ
	K.box(self, Vector3(0.1, 0.035, 0.02), Vector3(0, 0.69, z_vai - 0.075), K.mat(KINH, false, 0.1))  # kính mũ
	for s in [-1, 1]:
		# Tay vươn tới ghi đông
		K.box(self, Vector3(0.05, 0.05, 0.27), Vector3(s * 0.13, 0.55, -0.08), ao, Vector3(-25 if not cui else -10, 0, 0))
		# Đùi và cẳng chân
		K.box(self, Vector3(0.07, 0.07, 0.2), Vector3(s * 0.08, 0.41, 0.03), quan)
		K.box(self, Vector3(0.06, 0.2, 0.06), Vector3(s * 0.09, 0.29, -0.07), quan)
		K.box(self, Vector3(0.06, 0.04, 0.09), Vector3(s * 0.09, 0.19, -0.09), K.mat(DEN))  # dép
