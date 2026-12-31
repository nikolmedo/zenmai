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


## A body that still covers ground has to step: legs that close while it moves are seen to slide.
func test_legs_step_until_the_body_halts() -> void:
	var walker := ActorRig.new()
	for speed: float in [1.2, 0.8, 0.4]:
		var covered := 0.0
		for i in 60:
			var before := walker.stride
			walker.travel(1.0 / 60.0, speed)
			covered += wrapf(walker.stride - before, -PI, PI)
		check(covered > 1.0, "steps at %.1f m/s" % speed)
	for i in 60:
		walker.travel(1.0 / 60.0, 0.0)
	check(absf(sin(walker.stride)) < 0.01, "and the feet come together once it stops")
	walker.free()
