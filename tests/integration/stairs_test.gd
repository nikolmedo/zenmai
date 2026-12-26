extends TestCase
## The steps the feet ask for are the steps that are drawn and the ramps that carry the body.


func test_treads_climb_one_step_at_a_time() -> void:
	for flight in CityStairs.flights():
		check(flight.noses.size() == flight.tops.size() and flight.noses.size() >= 5, "steps")
		var last := 0.0
		for i in flight.tops.size():
			var rise := flight.tops[i] - last
			check(rise > 0.1 and rise < 0.35, "step %d rises %.2f" % [i, rise])
			check(i == 0 or flight.noses[i] > flight.noses[i - 1] + 0.3, "step %d has a tread" % i)
			last = flight.tops[i]


func test_stairs_arrive_at_their_floors() -> void:
	var flights := CityStairs.flights()
	check(absf(flights[0].tops[-1] - CityLayout.PLATEAU_Y) < 0.001, "shrine")
	check(absf(flights[1].tops[-1] - CityLandmarks.LIGHTHOUSE_RISE * 5) < 0.01, "lighthouse")
	check(absf(flights[2].tops[-1] - CityLandmarks.DECK_Y) < 0.001, "station")


func test_footholds_lie_on_their_tread() -> void:
	for flight in CityStairs.flights():
		for i in 200:
			var s := lerpf(-1.0, flight.noses[-1] + 1.0, i / 199.0)
			var p := flight.foot + flight.way * s
			p.y = flight.slope(p)
			check(CityStairs.at(p) == flight, "on the stair at %.2f" % s)
			var spot := flight.foothold(p, 0.12)
			check(absf(spot.y - flight.tread(spot)) < 0.001, "foothold at %.2f" % s)
			check(absf(flight.along(spot) - s) < 0.32, "foothold near %.2f" % s)
			# The even slope runs between the treads, never a whole step off them.
			check(absf(flight.slope(p) - flight.tread(p)) <= flight.rise * 0.55, "slope at %.2f" % s)


func test_level_ground_is_nobodys_stair() -> void:
	for p: Vector3 in [Vector3(20, 0, 30), Vector3(CityLayout.STAIR_X, 0, -70), Vector3(CityLayout.STAIR_X, 12, -108), Vector3(CityLayout.STAIR_X, 0, -90)]:
		check(CityStairs.at(p) == null, "%s" % p)


func test_a_leg_bends_to_where_the_foot_is() -> void:
	for to: Vector3 in [Vector3(0, -0.7, 0), Vector3(0, -0.5, -0.3), Vector3(0, -0.45, 0.35)]:
		var bend := ActorRig._bend(to, 0.36, 0.4276) * PI / 180.0
		var knee := Vector3(0, -0.36, 0).rotated(Vector3.RIGHT, bend.x)
		var foot := knee + Vector3(0, -0.4276, 0).rotated(Vector3.RIGHT, bend.x + bend.y)
		check(foot.distance_to(to) < 0.005, "%s reached %s" % [to, foot])
		check(bend.y <= 0.0, "knees bend one way")


func test_3d_leg_ik_stays_upright_even_on_high_diagonal_steps() -> void:
	var targets: Array[Vector3] = [
		Vector3(0.0, -0.7, 0.0),
		Vector3(0.12, -0.45, -0.38),
		Vector3(-0.06, 0.04, -0.64),
		Vector3(0.14, -0.05, -0.58),
		Vector3(-0.12, -0.35, 0.48),
	]
	for to in targets:
		var ik := ActorRig._leg_ik(to, 0.36, HumanModel.BALL)
		var thigh: Basis = ik[0]
		var knee_rad: float = ik[1]
		var knee := thigh * Vector3(0, -0.36, 0)
		var foot := knee + thigh * (Basis(Vector3.RIGHT, knee_rad) * Vector3(0, -HumanModel.BALL, 0))
		check(foot.distance_to(to) < 0.005, "3d ik %s reached %s" % [to, foot])
		check(knee_rad <= 0.0, "3d knee bends one way for %s" % to)
		check(absf(thigh.determinant() - 1.0) < 0.001, "orthonormal thigh for %s" % to)
		var tilt := rad_to_deg(acos(clampf(thigh.x.dot(Vector3.RIGHT), -1.0, 1.0)))
		check(tilt < 25.0, "knee hinge stays upright (%.1f deg) for %s" % [tilt, to])


func test_diagonal_foothold_does_not_pull_back_farther_than_next_tread() -> void:
	for flight in CityStairs.flights():
		var mid := flight.noses.size() / 2
		var s := flight.noses[mid] - 0.015
		var p := flight.foot + flight.way * s
		var spot := flight.foothold(p, 0.14, 0.0, CityStairs.EDGE)
		check(absf(spot.y - flight.tread(spot)) < 0.001, "diagonal foothold on tread")
		check(absf(flight.along(spot) - s) < 0.09, "diagonal foothold steps onto closer tread")
