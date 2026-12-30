class_name UiKokoroModel
extends Node3D
## Display piece for the pictures of a kokoro: its cut gem in a brass movement. Each one has its own gearing.

var joints := {} ## the photo lab asks every model for its joints


func build(id: String, color: Color) -> void:
	var order := maxi(["ember", "dew", "gale", "rock", "echo", "lantern", "shadow", "bell", "dawn"].find(id), 0)
	var teeth: int = [8, 12, 10, 6, 14, 9, 7, 16, 12][order]
	var kit := ArmorKit.new()
	kit.disc(Vector3(0, 0, 0.12), Vector3.FORWARD, 1.32, 0.16, ArmorKit.FRAME, ArmorKit.FRAME, 36)
	kit.hexagon(Vector3(0, 0, 0.02), Vector3.FORWARD, 1.2, 0.18, ArmorKit.BRASS, 0.06)
	if id == "dawn":
		# The first one ever wound: a sun in place of a gear, with noon at the top.
		var sun := MeshKit.at(Vector3(0, 0, 0.08))
		KarakuriHeads.rays(kit, sun, [0, 3, 6, 9], 1.2, 1.92, 0.2, 0.16, KarakuriParts.PAINT.zenith[1])
		KarakuriHeads.rays(kit, sun, [1, 2, 4, 5, 7, 8, 10, 11], 1.2, 1.66, 0.15, 0.13, KarakuriParts.PAINT.zenith[0])
		teeth = 0
	for i in teeth:
		var turn := TAU * i / teeth
		var at := Vector3(sin(turn), cos(turn), 0) * 1.36
		kit.armor(at + Vector3(0, 0, 0.08), Vector3(0.3 if teeth < 10 else 0.2, 0.32, 0.2), ArmorKit.BRASS if i % 2 == 0 or teeth % 2 else ArmorKit.STEEL,
			{"deg": Vector3(0, 0, -rad_to_deg(turn))})
	for i in 6:
		var turn := TAU * (i + 0.5) / 6.0
		kit.hexagon(Vector3(sin(turn), cos(turn), -0.12) * 1.02, Vector3.FORWARD, 0.075, 0.08, ArmorKit.STEEL, 0.02)
	_show(kit.to_mesh(false), Toon.robot_material(Color.WHITE, {"gloss": 0.62, "metal": 1.0, "rim": 0.18, "grain": 0.68}))
	var gem := _show(KarakuriParts.kokoro(), Toon.material(color, {"glow": 0.45}))
	gem.position.z = -0.22
	gem.scale = Vector3.ONE * 0.84


func snap(_anim: String, _at: float) -> void:
	pass


func _show(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.set_surface_override_material(0, material)
	add_child(node)
	return node
