class_name Player
extends CharacterBody3D
## Third-person walker with an orbit camera. Keyboard + mouse or gamepad.

const WALK := 3.0
const RUN := 6.8
const JUMP := 6.1
# Lighter at the top of the jump, heavier on the way down: reads as weight, not as floating.
const GRAVITY_UP := 17.0
const GRAVITY_TOP := 11.0
const GRAVITY_DOWN := 25.0
const PUSH_TIME := 0.09 ## knees bend before the feet leave the ground
const FORGIVE := 0.12 ## a jump pressed this early, or this late after an edge, still counts

var model: HumanModel
var enabled := true
var yaw := 0.0
var _pitch := -0.16
var _arm := SpringArm3D.new()
var _camera := Camera3D.new()
var _reach := 3.7 ## how far behind the lens is: shortens at once, stretches back slowly
var _step := 0.0
var _push := -1.0 ## time left of the bend before a jump; negative when there is none
var _asked := 9.0 ## seconds since jump was pressed
var _loose := 0.0 ## seconds since the ground was left
var _airborne := false
var _fall := 0.0
var _before := Vector3.ZERO ## body position one physics tick ago, to draw between ticks
var _shown := Vector3.ZERO
## Tells how far over the floor the ground is drawn under a point: `lift.call(point, standing still)`. See CityBuilder.lift().
var lift := Callable():
	set(value):
		lift = value
		if model:
			model.paving = value
var _raised := 0.0 ## how far the model is shown over the body, to stand on the paving and not in it


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.3 # down a stair the feet keep to the slope instead of falling from one bit of it to the next
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.32
	shape.shape.height = 1.6
	shape.position.y = 0.8
	add_child(shape)
	_arm.top_level = true
	_arm.spring_length = 3.7
	_arm.margin = 0.25
	_arm.shape = SphereShape3D.new()
	_arm.shape.radius = 0.2
	_arm.add_excluded_object(get_rid())
	add_child(_arm)
	_camera.fov = 58.0
	_camera.h_offset = 0.38
	_camera.far = 700.0
	_camera.top_level = true
	add_child(_camera)
	refresh_look()


func refresh_look() -> void:
	if model:
		model.queue_free()
	model = HumanModel.new()
	add_child(model)
	model.build(Game.session.state.look.merged({"watch": true}, true))
	model.stairs = CityStairs.at
	model.paving = lift
	model.play("move")


func place(at: Transform3D) -> void:
	global_position = at.origin + Vector3.UP * 0.1
	yaw = at.basis.get_euler().y
	model.rotation.y = yaw
	velocity = Vector3.ZERO
	_push = -1.0
	_airborne = false
	_before = global_position
	_shown = global_position
	_reach = _arm.spring_length
	_follow(1.0, 1.0)


func activate_camera() -> void:
	_camera.make_current()


## Pressed at a run against something low, the body is now and then left a hand deep in the floor for as long as the
## push lasts: seen at the low wall by the first ring, one run in two. The floor under its middle is asked every step,
## and the body put back on it.
func _stay_on_floor() -> void:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.position.y > global_position.y + 0.02:
		global_position.y = hit.position.y


func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative * 0.0028)


func _physics_process(delta: float) -> void:
	var stick := Vector2.ZERO
	if enabled:
		_look(Input.get_vector("look_left", "look_right", "look_up", "look_down") * delta * Vector2(2.8, 1.9))
		stick = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var running := enabled and Input.is_action_pressed("run")
	var goal := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw) * (RUN if running else WALK) * _on_steps()
	var flat := Vector3(velocity.x, 0, velocity.z)
	# Quick to start and stop on the ground, committed in the air.
	var grip := 3.0 if _airborne else (10.0 if goal.length() >= flat.length() else 12.0)
	flat = flat.lerp(goal, 1.0 - exp(-delta * grip))
	if goal == Vector3.ZERO and flat.length() < 0.08:
		flat = Vector3.ZERO
	velocity.x = flat.x
	velocity.z = flat.z
	_jump(delta)
	_before = global_position
	move_and_slide()
	_stay_on_floor()
	if _airborne and is_on_floor() and velocity.y <= 0.01:
		_airborne = false
		model.land(_fall)
		if _fall > 3.0:
			Audio.play("step")
			Dust.puff(get_parent(), global_position)
	_step += flat.length() * delta
	var each := model.step_cycle() / 2 if model.gait and model.gait.on > 0.5 else 1.85 if running else 1.0
	if _step > each and is_on_floor():
		_step = 0.0
		Audio.play("step")


## Steps are taken at an easier pace, the steeper the easier.
func _on_steps() -> float:
	var flight := CityStairs.at(global_position)
	return 1.0 - 0.6 * absf(flight.steep(global_position)) if flight else 1.0


func _jump(delta: float) -> void:
	_asked += delta
	if enabled and Input.is_action_just_pressed("jump"):
		_asked = 0.0
	_loose = 0.0 if is_on_floor() else _loose + delta
	if _asked < FORGIVE and _push < 0.0 and not _airborne and _loose < FORGIVE:
		_push = PUSH_TIME
		_asked = 9.0
	if _push >= 0.0:
		_push -= delta
		if _push < 0.0:
			velocity.y = JUMP
			_airborne = true
			return
	if is_on_floor():
		return
	_airborne = _airborne or _loose > 0.15
	# Letting go early makes a short hop.
	if velocity.y > 2.4 and enabled and not Input.is_action_pressed("jump"):
		velocity.y = lerpf(velocity.y, 2.4, 1.0 - exp(-delta * 16.0))
	var pull := GRAVITY_TOP if absf(velocity.y) < 1.4 else (GRAVITY_UP if velocity.y > 0.0 else GRAVITY_DOWN)
	velocity.y = maxf(velocity.y - pull * delta, -30.0)
	_fall = maxf(-velocity.y, 0.0)


## Everything visible moves at the screen's rate, between the last two physics ticks.
func _process(delta: float) -> void:
	var at := _before.lerp(global_position, Engine.get_physics_interpolation_fraction())
	# Curbs and steps are climbed smoothly; jumps keep their exact height.
	at.y = at.y if _airborne else lerpf(_shown.y, at.y, 1.0 - exp(-delta * 20.0))
	_shown = at
	if lift.is_valid() and not _airborne: # in the air it keeps the height it left with, and lands on the new one
		_raised = lerpf(_raised, lift.call(global_position, velocity.length() < 0.2), 1.0 - exp(-delta * 20.0))
	model.global_position = at + Vector3.UP * _raised
	var flat := Vector2(velocity.x, velocity.z)
	var turning := 0.0
	if flat.length() > 0.3:
		var from := model.rotation.y
		model.rotation.y = lerp_angle(from, atan2(-flat.x, -flat.y), 1.0 - exp(-delta * (5.0 if _airborne else 11.0)))
		turning = angle_difference(from, model.rotation.y) / maxf(delta, 0.001)
	model.brace = 1.3 if _push >= 0.0 else 0.0
	model.rise = velocity.y
	model.travel(0.0 if _airborne else delta, flat.length(), turning)
	model.play("jump" if _airborne else "move")
	_camera.fov = lerpf(_camera.fov, 58.0 + 6.0 * smoothstep(WALK, RUN, flat.length()), 1.0 - exp(-delta * 4.0))
	# The view lags a little behind a jump, so the height is felt.
	_retreat(delta)
	_follow(1.0 - exp(-delta * 16.0), 1.0 - exp(-delta * (6.0 if _airborne else 11.0)))


func _look(amount: Vector2) -> void:
	amount *= UiSettings.value("camera_speed") / 100.0
	if UiSettings.value("invert_y"):
		amount.y = -amount.y
	yaw = wrapf(yaw - amount.x, -PI, PI)
	_pitch = clampf(_pitch - amount.y, -1.1, 0.25)


func _follow(weight: float, weight_up: float) -> void:
	var goal := _shown + Vector3.UP * 1.45
	var at := _arm.global_position.lerp(goal, weight)
	at.y = lerpf(_arm.global_position.y, goal.y, weight_up)
	_arm.global_position = at
	_arm.rotation = Vector3(_pitch, yaw, 0)
	_camera.global_transform = _arm.global_transform.translated_local(Vector3(0, 0, _reach))
	# With a wall behind, the lens would end up inside the player's hair.
	model.visible = _reach > 1.1


## An awning crossed in the middle of a jump must not make the view pump in and out.
func _retreat(delta: float) -> void:
	var room := _arm.get_hit_length()
	_reach = room if room < _reach else lerpf(_reach, room, 1.0 - exp(-delta * 2.5))
