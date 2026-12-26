extends TestCase
## The beat of a sweeping robot, felt out on made-up ground.

## Walls of the ground, as (x, z) boxes; everything else is clear.
var _walls: Array[Rect2] = []
var _asked := 0


func _free(at: Vector3, girth: float) -> bool:
	_asked += 1
	for wall in _walls:
		if wall.grow(girth).has_point(Vector2(at.x, at.z)):
			return false
	return true


func _survey(home := Vector3.ZERO) -> Sweeper.Beat:
	var beat := Sweeper.Beat.new(home, 0.3, _free)
	var legs := 0
	while not beat.done and legs < 400:
		var before := _asked
		beat.survey()
		check(_asked - before <= 60, "one leg asks for too much in a frame: %d" % (_asked - before))
		legs += 1
	check(beat.done, "the beat is never done")
	return beat


## Metres of every leg that are not clear, sampled finer than they were felt out.
func _strays(beat: Sweeper.Beat) -> int:
	var strays := 0
	for a in beat.spots.size():
		for b: int in beat.ways[a]:
			for i in 201:
				strays += 0 if _free(beat.spots[a].lerp(beat.spots[b], i / 200.0), Sweeper.BODY) else 1
	return strays


func test_open_ground_gives_a_beat_that_leads_back() -> void:
	var beat := _survey()
	check(beat.spots.size() > 6, "few spots on open ground: %d" % beat.spots.size())
	for i in range(1, beat.spots.size()):
		check(0 in beat.ways[i] and i in beat.ways[0], "spot %d has no way home" % i)
		check(beat.spots[i].distance_to(Vector3.ZERO) <= Sweeper.Beat.REACH + 0.01, "spot %d is off the beat" % i)


func test_legs_keep_off_walls() -> void:
	_walls = [Rect2(1.2, -6, 0.4, 12), Rect2(-6, 2.0, 5, 0.3), Rect2(-2.4, -1.6, 0.2, 0.2), Rect2(-0.4, -4.0, 0.3, 0.3)]
	var beat := _survey()
	check(beat.spots.size() > 2, "no beat between the walls")
	equal(_strays(beat), 0, "samples inside a wall")


func test_a_corridor_is_walked_along() -> void:
	_walls = [Rect2(-9, 0.9, 18, 1), Rect2(-9, -1.9, 18, 1)]
	var beat := Sweeper.Beat.new(Vector3.ZERO, 0.0, _free)
	while not beat.done:
		beat.survey()
	equal(beat.spots.size(), 3, "spots in a corridor")
	equal(_strays(beat), 0, "samples inside a wall")


func test_no_room_leaves_it_at_home() -> void:
	_walls = [Rect2(-5, 0.7, 10, 1), Rect2(-5, -1.7, 10, 1), Rect2(0.7, -5, 1, 10), Rect2(-1.7, -5, 1, 10)]
	var beat := _survey()
	equal(beat.spots.size(), 1, "spots without room")
	check(beat.ways[0].is_empty(), "a way out of a corner")


## Metres from the middle of the robot to the tip of its arm, held at that tilt and turn.
func _reach(tilt: float, turn: float) -> float:
	var held := Transform3D(Basis.from_euler(Vector3(tilt, turn, 0)), CityTech.BOT_ARM)
	var furthest := 0.0
	for p in Sweeper._part("arm").get_faces():
		var at := held * p
		furthest = maxf(furthest, Vector2(at.x, at.z).length())
	return furthest


func test_the_arm_keeps_to_the_room_that_was_felt() -> void:
	for sway: float in [-0.04, 0.0, 0.04]:
		var out := _reach(Sweeper.FOLDED.x + sway, Sweeper.FOLDED.y)
		check(out <= Sweeper.GIRTH + 0.05, "held up, it reaches %.2f" % out)
	for tilt: float in [-0.05, 0.03, 0.5, 0.85]:
		for turn: float in [-0.36, -0.29, -0.12, 0.05, 0.12]:
			check(_reach(tilt, turn) <= Sweeper.SWING, "held out, it reaches %.2f" % _reach(tilt, turn))
