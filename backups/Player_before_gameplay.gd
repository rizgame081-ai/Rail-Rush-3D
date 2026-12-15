extends CharacterBody3D

const RUN_SPEED = 10.0
const LANE_DISTANCE = 2.5
const LANE_CHANGE_SPEED = 12.0
const JUMP_FORCE = 8.0
const GRAVITY = 22.0

var lane = 1
var target_x = 0.0
var swipe_start = Vector2.ZERO
var touch_active = false

func _ready():
	_build_player()
	_build_camera()

func _physics_process(delta):
	velocity.z = -RUN_SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	position.x = move_toward(position.x, target_x, LANE_CHANGE_SPEED * delta)
	move_and_slide()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_change_lane(-1)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_change_lane(1)
		elif event.keycode == KEY_SPACE or event.keycode == KEY_UP or event.keycode == KEY_W:
			_jump()
	if event is InputEventScreenTouch:
		if event.pressed:
			swipe_start = event.position
			touch_active = true
		elif touch_active:
			_handle_swipe(event.position)
			touch_active = false

func _handle_swipe(end_position):
	var difference = end_position - swipe_start
	if difference.length() < 35.0:
		return
	if abs(difference.x) > abs(difference.y):
		if difference.x < 0.0:
			_change_lane(-1)
		else:
			_change_lane(1)
	elif difference.y < 0.0:
		_jump()

func _change_lane(direction):
	lane = clampi(lane + direction, 0, 2)
	target_x = (lane - 1) * LANE_DISTANCE

func _jump():
	if is_on_floor():
		velocity.y = JUMP_FORCE

func _build_player():
	var collision = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.9
	collision.shape = shape
	collision.position.y = 0.95
	add_child(collision)

	var blue = StandardMaterial3D.new()
	blue.albedo_color = Color(0.05, 0.3, 0.95)
	var body = MeshInstance3D.new()
	var body_mesh = CapsuleMesh.new()
	body_mesh.radius = 0.35
	body_mesh.height = 1.1
	body.mesh = body_mesh
	body.position.y = 1.1
	body.material_override = blue
	add_child(body)

	var head = MeshInstance3D.new()
	var head_mesh = SphereMesh.new()
	head_mesh.radius = 0.3
	head_mesh.height = 0.6
	head.mesh = head_mesh
	head.position.y = 1.95
	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.85, 0.55, 0.35)
	head.material_override = skin
	add_child(head)

	var arm_mesh = CapsuleMesh.new()
	arm_mesh.radius = 0.12
	arm_mesh.height = 0.8
	for side in [-1, 1]:
		var arm = MeshInstance3D.new()
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 0.43, 1.1, 0.0)
		arm.material_override = blue
		add_child(arm)

	var leg_mesh = CapsuleMesh.new()
	leg_mesh.radius = 0.15
	leg_mesh.height = 0.8
	var pants = StandardMaterial3D.new()
	pants.albedo_color = Color(0.12, 0.12, 0.16)
	for side in [-1, 1]:
		var leg = MeshInstance3D.new()
		leg.mesh = leg_mesh
		leg.position = Vector3(side * 0.18, 0.4, 0.0)
		leg.material_override = pants
		add_child(leg)

func _build_camera():
	var camera = Camera3D.new()
	camera.position = Vector3(0.0, 6.0, 11.0)
	camera.rotation_degrees = Vector3(-25.0, 0.0, 0.0)
	camera.current = true
	camera.far = 150.0
	add_child(camera)
