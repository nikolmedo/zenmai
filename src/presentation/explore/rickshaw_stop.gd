class_name RickshawStop
extends Node3D
## Sign of the wind-up rickshaw: rides to any stop already visited.

const STOPS := {"plaza": "The plaza", "cable_car": "The cable car", "stadium": "High Tide Stadium",
	"shrine": "The shrine", "lighthouse": "The lighthouse", "pier": "Pier 7"}


func _ready() -> void:
	var dark := Toon.robot_material(Color("33405a"), {"gloss": 0.42, "metal": 0.85, "rim": 0.14, "grain": 0.40})
	var teal := Toon.robot_material(Color("1fb6c4"), {"gloss": 0.48, "metal": 0.2, "rim": 0.14, "grain": 0.35})
	_part(_box(Vector3(0.5, 0.1, 0.5)), dark, Vector3(0, 0.05, 0))
	_part(_box(Vector3(0.1, 1.85, 0.1)), dark, Vector3(0, 0.95, 0))
	_part(_box(Vector3(0.78, 0.6, 0.08)), teal, Vector3(0, 2.4, 0))
	_part(_box(Vector3(0.86, 0.07, 0.12)), Toon.robot_material(Color("ffc23c"), {"gloss": 0.52, "metal": 0.9, "rim": 0.14, "grain": 0.40}), Vector3(0, 2.73, 0))
	# A gear on both faces and the name on a small plate below.
	var white := Toon.robot_material(Color("fff8e8"), {"gloss": 0.38, "metal": 0.0, "rim": 0.12, "grain": 0.30})
	_part(GearHunt.mesh(), white, Vector3(0, 2.4, 0)).scale = Vector3(0.75, 0.75, 1.1)
	_part(_box(Vector3(0.9, 0.2, 0.09)), white, Vector3(0, 1.98, 0))
	for side: float in [1.0, -1.0]:
		var name_plate := Label3D.new()
		name_plate.text = "RICKSHAW"
		name_plate.font = UiTheme.bold_font()
		name_plate.font_size = 64
		name_plate.pixel_size = 0.0024
		name_plate.modulate = Color("22304a")
		name_plate.outline_size = 0
		name_plate.position = Vector3(0, 1.98, 0.05 * side)
		name_plate.rotation.y = 0.0 if side > 0.0 else PI
		add_child(name_plate)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 2.7, 0.5)
	shape.shape = box
	shape.position = Vector3(0, 1.35, 0)
	body.add_child(shape)
	add_child(body)


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _part(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
	return node
