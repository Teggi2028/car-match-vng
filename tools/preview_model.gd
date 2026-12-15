# Chụp ảnh xem trước một model 3D từ nhiều góc, lưu PNG rồi thoát.
# Cách chạy (cần màn hình, không chạy --headless được):
#   godot --path . --script tools/preview_model.gd -- <file_model.gd> <thư_mục_lưu>
# Nhiều model cùng lúc: nối đường dẫn bằng dấu phẩy, model xếp thành lưới 2 cột.
extends SceneTree

const GOC := {
	"cheo_truoc": Vector3(1.1, 0.9, -1.3),
	"cheo_sau": Vector3(-1.1, 0.9, 1.3),
	"goc_game": Vector3(0.0, 1.6, 1.1),
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var model_path := args[0] if args.size() > 0 else "res://scripts/models/xe_cuu_thuong.gd"
	var out_dir := args[1] if args.size() > 1 else "user://preview"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var world := Node3D.new()
	root.add_child(world)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#EFE6D2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF6E6")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	world.add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6, 6)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#D9CCB0")
	ground.material_override = gm
	world.add_child(ground)

	var paths := model_path.split(",")
	var cols := mini(2, paths.size())
	var rows := ceili(paths.size() / float(cols))
	for i in paths.size():
		var model := Node3D.new()
		model.set_script(load(paths[i].strip_edges()))
		model.position = Vector3((i % cols - (cols - 1) / 2.0) * 1.0, 0, (i / cols - (rows - 1) / 2.0) * 1.3)
		world.add_child(model)
	var xa := 1.0 if paths.size() == 1 else 1.0 + rows * 0.55

	var cam := Camera3D.new()
	cam.fov = 35
	world.add_child(cam)

	for ten in GOC:
		var pos: Vector3 = GOC[ten] * 1.9 * xa
		cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.3, 0) - pos), pos)
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = out_dir.path_join(ten + ".png")
		root.get_texture().get_image().save_png(path)
		print("Đã lưu ", path)
	quit()
