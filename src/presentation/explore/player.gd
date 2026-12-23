class_name Player
extends CharacterBody3D
## Third-person walker with an orbit camera. Keyboard + mouse or gamepad.

const WALK := 3.4
const RUN := 6.8
const GRAVITY := 18.0
const JUMP := 6.0

var model: HumanModel
var enabled := true
var yaw := 0.0
var _pitch := -0.22
var _arm := SpringArm3D.new()
var _camera := Camera3D.new()
var _step := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.32
	shape.shape.height = 1.6
	shape.position.y = 0.8
	add_child(shape)
	_arm.top_level = true
	_arm.spring_length = 4.6
	_arm.margin = 0.25
	_arm.shape = SphereShape3D.new()
	_arm.shape.radius = 0.2
	_arm.add_excluded_object(get_rid())
	add_child(_arm)
	_camera.fov = 62.0
	_camera.far = 700.0
	_arm.add_child(_camera)
	refresh_look()


func refresh_look() -> void:
	if model:
		model.queue_free()
	model = HumanModel.new()
	add_child(model)
	model.build(Game.session.state.look)
	model.play("idle")


func place(at: Transform3D) -> void:
	global_position = at.origin + Vector3.UP * 0.1
	yaw = at.basis.get_euler().y
	model.rotation.y = yaw
	velocity = Vector3.ZERO
	_follow(1.0)


func activate_camera() -> void:
	_camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative * 0.0028)


func _physics_process(delta: float) -> void:
	var stick := Vector2.ZERO
	if enabled:
		_look(Input.get_vector("look_left", "look_right", "look_up", "look_down") * delta * Vector2(2.8, 1.9))
		stick = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var running := enabled and Input.is_action_pressed("run")
	var goal := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw) * (RUN if running else WALK)
	velocity.x = move_toward(velocity.x, goal.x, delta * 28.0)
	velocity.z = move_toward(velocity.z, goal.z, delta * 28.0)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif enabled and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP
	move_and_slide()
	var flat := Vector2(velocity.x, velocity.z).length()
	if flat > 0.3:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-velocity.x, -velocity.z), minf(1.0, delta * 12.0))
		_step += flat * delta
		if _step > (2.4 if running else 1.5) and is_on_floor():
			_step = 0.0
			Audio.play("step")
	model.play("run" if flat > 4.6 else ("walk" if flat > 0.3 else "idle"))
	_follow(minf(1.0, delta * 14.0))


func _look(amount: Vector2) -> void:
	amount *= UiSettings.value("camera_speed") / 100.0
	if UiSettings.value("invert_y"):
		amount.y = -amount.y
	yaw = wrapf(yaw - amount.x, -PI, PI)
	_pitch = clampf(_pitch - amount.y, -1.1, 0.25)


func _follow(weight: float) -> void:
	_arm.global_position = _arm.global_position.lerp(global_position + Vector3.UP * 1.55, weight)
	_arm.rotation = Vector3(_pitch, yaw, 0)
	# With a wall behind, the lens would end up inside the player's hair.
	model.visible = _arm.get_hit_length() > 1.3
