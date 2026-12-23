extends SceneTree
# Renders a trivial toon-shaded scene and saves a PNG: checks the GPU driver.
func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("7cc8ea")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("a9b4e6")
	env.environment.ambient_light_energy = 0.6
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var shader := Shader.new()
	shader.code = "shader_type spatial; uniform vec3 tint : source_color; void fragment(){ALBEDO=tint;} void light(){float b=smoothstep(0.02,0.08,dot(NORMAL,LIGHT)*ATTENUATION);DIFFUSE_LIGHT+=b*LIGHT_COLOR/PI;}"
	for item in [[SphereMesh.new(), Vector3(-1.2, 1, 0), "e2543b"], [BoxMesh.new(), Vector3(1.2, 0.5, 0), "2f9fa8"], [PlaneMesh.new(), Vector3.ZERO, "f6ead2"]]:
		var node := MeshInstance3D.new()
		node.mesh = item[0]
		node.position = item[1]
		if item[0] is PlaneMesh:
			item[0].size = Vector2(12, 12)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("tint", Color(item[2]))
		node.material_override = mat
		world.add_child(node)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.6, 5.5), Vector3(0, 0.6, 0))
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/smoke.png")
	print("renderer=", RenderingServer.get_video_adapter_name(), " ", RenderingServer.get_video_adapter_api_version())
	quit()
