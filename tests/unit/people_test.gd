extends TestCase
## What the bodies and the clothes of people are made of.


## One point that is no number, and Godot does not draw the whole piece once it bends: a jacket, with its trunk in it.
func test_every_piece_of_everybody_has_a_size() -> void:
	var looks := {}
	for id: String in catalog.allies:
		looks[id] = catalog.allies[id].look
	for id: String in catalog.rivals:
		looks[id] = catalog.rivals[id].look
	for top: String in ["tshirt", "jacket", "blazer", "hoodie", "vest", "haori", "uniform", "apron"]:
		for pattern in 6:
			looks["%s %d" % [top, pattern]] = {"top": top, "pattern": pattern, "body": "mf"[pattern % 2]}
	for who: String in looks:
		var pieces := HumanParts.meshes(HumanModel.complete(looks[who]))
		for part: String in pieces:
			var mesh := pieces[part] as ArrayMesh
			if mesh and mesh.get_surface_count() > 0:
				equal(mesh.get_aabb().is_finite(), true, "%s of %s" % [part, who])
