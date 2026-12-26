extends "res://tools/playthrough.gd"
## Bakes src/presentation/world/sky/street.png, the panorama that glass reflects. Run after large changes to the avenue:
## tools/shot.sh res://tools/bake_street.gd -- bake ; then tools/godot.sh --headless --path . --import

const SIZE := 512
const OUT := Vector2i(1024, 512)
const EYE := Vector3(62.5, 6.0, 4.0)


func _bake(_game: Node, _main: Node, city: Node) -> void:
	await create_timer(1.0).timeout
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.world_3d = root.world_3d
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.fov = 90
	camera.far = 700
	view.add_child(camera)
	city.player.visible = false
	# The panorama is light, not a picture: the grade goes on once, over whatever reflects it.
	for holder: WorldEnvironment in root.find_children("*", "WorldEnvironment", true, false):
		holder.environment.tonemap_exposure = 1.0
		holder.environment.adjustment_enabled = false
	var faces: Array[Image] = []
	var bases: Array[Basis] = [Basis(), Basis(Vector3.UP, -PI / 2), Basis(Vector3.UP, PI), Basis(Vector3.UP, PI / 2), Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.RIGHT, -PI / 2)]
	for b in bases:
		camera.global_transform = Transform3D(b, EYE)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		faces.append(view.get_texture().get_image())
	var out := Image.create_empty(OUT.x, OUT.y, false, Image.FORMAT_RGB8)
	for y in OUT.y:
		for x in OUT.x:
			var a := ((x + 0.5) / OUT.x - 0.5) * TAU
			var e := (0.5 - (y + 0.5) / OUT.y) * PI
			var d := Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))
			for f in 6:
				var l := bases[f].inverse() * d
				if -l.z >= maxf(absf(l.x), absf(l.y)) - 0.0001:
					out.set_pixel(x, y, faces[f].get_pixel(clampi(int((l.x / -l.z * 0.5 + 0.5) * SIZE), 0, SIZE - 1), clampi(int((0.5 - l.y / -l.z * 0.5) * SIZE), 0, SIZE - 1)))
					break
	out.save_png("res://src/presentation/world/sky/street.png")
	print("baked")
