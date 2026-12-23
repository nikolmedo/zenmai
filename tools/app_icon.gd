extends SceneTree
## Renders assets/ui/icon.png and icon.ico from the game's own robot. Run with tools/shot.sh.


func _initialize() -> void:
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
	camera.look_at_from_position(head + Vector3(0, 0.08, -1.7), head + Vector3(0, 0.0, 0))
	camera.make_current()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var art := view.get_texture().get_image()
	art.convert(Image.FORMAT_RGBA8)
	var icon := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	for y in 512:
		for x in 512:
			var out := Vector2(maxf(absf(x - 255.5) - 176, 0), maxf(absf(y - 255.5) - 176, 0)).length()
			var tone := Color("1fb6c4").lerp(Color("124a78"), y / 511.0)
			tone.a = clampf(80.0 - out, 0.0, 1.0)
			icon.set_pixel(x, y, tone)
	var plate := icon.duplicate()
	icon.blend_rect(art, Rect2i(0, 0, 512, 512), Vector2i.ZERO)
	for y in 512:
		for x in 512:
			var colour := icon.get_pixel(x, y)
			colour.a = plate.get_pixel(x, y).a
			icon.set_pixel(x, y, colour)
	icon.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	icon.save_png("res://assets/ui/icon.png")
	_save_ico(icon)
	print("icon ready")
	quit()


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
