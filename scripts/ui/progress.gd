# Lưu tiến độ người chơi: số sao từng màn và bật/tắt âm thanh (file user://progress.cfg).
extends RefCounted

static var path := "user://progress.cfg"  # test đổi sang file khác để không ghi đè tiến độ thật

static var _cfg: ConfigFile


static func _load() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(path)  # chưa có file thì để trống
	return _cfg


static func stars(level: int) -> int:
	return int(_load().get_value("sao", str(level), 0))


## Chỉ ghi khi số sao mới cao hơn kỷ lục cũ.
static func set_stars(level: int, value: int) -> void:
	if value > stars(level):
		_load().set_value("sao", str(level), value)
		_cfg.save(path)


static func muted() -> bool:
	return bool(_load().get_value("cai_dat", "tat_tieng", false))


static func set_muted(value: bool) -> void:
	_load().set_value("cai_dat", "tat_tieng", value)
	_cfg.save(path)


static func music_off() -> bool:
	return bool(_load().get_value("cai_dat", "tat_nhac", false))


static func set_music_off(value: bool) -> void:
	_load().set_value("cai_dat", "tat_nhac", value)
	_cfg.save(path)
