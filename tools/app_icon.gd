extends SceneTree
## Builds assets/ui/icon.png (512x512 rounded squircle) and multi-size assets/ui/icon.ico from icon_source.jpg,
## falling back to a live 3D render if no source artwork is present.

const SOURCE := "res://assets/ui/icon_source.jpg"


func _initialize() -> void:
	var art: Image
	if FileAccess.file_exists(SOURCE):
		art = Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
		art.convert(Image.FORMAT_RGBA8)
		# Crop gently to 90% center so the clockwork emblem reads boldly even at 16px and 32px.
		var w := art.get_width()
		var h := art.get_height()
		var side := mini(w, h)
		var crop := int(round(side * 0.88))
		var region := Rect2i((w - crop) / 2, (h - crop) / 2, crop, crop)
		art = art.get_region(region)
		art.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	else:
		art = await _render_fallback()
	var icon := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	const RADIUS := 104.0
	const HALF := 255.5
	const INNER := HALF - RADIUS
	for y in 512:
		for x in 512:
			var dx := maxf(absf(x - HALF) - INNER, 0.0)
			var dy := maxf(absf(y - HALF) - INNER, 0.0)
			var dist := Vector2(dx, dy).length() - RADIUS
			var alpha := clampf(0.5 - dist, 0.0, 1.0)
			var col := art.get_pixel(x, y)
			# Subtle metallic inner edge highlight around the squircle rim for crisp desktop separation.
			var rim := clampf(1.0 - absf(dist + 3.0) / 3.2, 0.0, 1.0) * (0.22 if y < 256 else 0.09)
			col = col.lerp(Color("a8e8ff"), rim)
			col.a = alpha
			icon.set_pixel(x, y, col)
	icon.save_png("res://assets/ui/icon.png")
	_save_ico(icon)
	print("icon ready")
	quit()


func _render_fallback() -> Image:
	var view := SubViewport.new()
	view.size = Vector2i(512, 512)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := Node3D.new()
	view.add_child(world)
	load("res://src/presentation/shaders/toon.gd").add_daylight(world)
	for node in world.find_children("*", "WorldEnvironment", true, false):
		node.environment.background_mode = Environment.BG_CLEAR_COLOR
	var robot: Node3D = load("res://src/presentation/actors/karakuri_model.gd").new()
	world.add_child(robot)
	robot.build({"head": "tsubame", "torso": "tsubame", "arm_r": "kamado", "arm_l": "tsubame", "legs": "tsubame"}, Color("ff7a4d"))
	robot.rotation.y = 0.45
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.fov = 24
	await create_timer(0.4).timeout
	var head: Vector3 = robot.slot_position("head")
	camera.look_at_from_position(head + Vector3(0, 0.08, -1.7), head)
	camera.make_current()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := view.get_texture().get_image()
	out.convert(Image.FORMAT_RGBA8)
	return out


## An .ico is a small table followed by one PNG per size.
func _save_ico(icon: Image) -> void:
	var sizes: Array[int] = [256, 128, 64, 48, 32, 16]
	var pictures: Array[PackedByteArray] = []
	for size in sizes:
		var small: Image = icon.duplicate()
		small.resize(size, size, Image.INTERPOLATE_LANCZOS)
		pictures.append(small.save_png_to_buffer())
	var file := FileAccess.open("res://assets/ui/icon.ico", FileAccess.WRITE)
	for value: int in [0, 1, sizes.size()]:
		file.store_16(value)
	var offset := 6 + 16 * sizes.size()
	for i in sizes.size():
		for value: int in [sizes[i] % 256, sizes[i] % 256, 0, 0]:
			file.store_8(value)
		file.store_16(1)
		file.store_16(32)
		file.store_32(pictures[i].size())
		file.store_32(offset)
		offset += pictures[i].size()
	for picture in pictures:
		file.store_buffer(picture)
	file.close()
