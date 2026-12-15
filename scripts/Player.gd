extends CharacterBody3D

signal crashed
signal jumped

const RUN_SPEED = 10.0
const LANE_DISTANCE = 2.5
const LANE_CHANGE_SPEED = 12.0
const JUMP_FORCE = 9.0
const GRAVITY = 22.0

var lane = 1
var target_x = 0.0
var swipe_start = Vector2.ZERO
var touch_active = false
var running = false
var current_speed = RUN_SPEED
var crash_sent = false
var run_time = 0.0
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D

func _ready():
	_build_player()
	_build_camera()

func reset_runner():
	lane = 1
	target_x = 0.0
	velocity = Vector3.ZERO
	position = Vector3.ZERO
	run_time = 0.0
	crash_sent = false
	current_speed = RUN_SPEED

func set_run_speed(value: float):
	current_speed = clampf(value, RUN_SPEED, 20.0)

func set_running(value: bool):
	running = value
	if not running:
		velocity = Vector3.ZERO
		position.x = target_x

func _physics_process(delta):
	if not running:
		return
	velocity.z = -current_speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	position.x = move_toward(position.x, target_x, LANE_CHANGE_SPEED * delta)
	move_and_slide()
	if global_position.y < -5.0 and not crash_sent:
		crash_sent = true
		crashed.emit()
		set_running(false)

func _process(delta):
	if not running:
		return
	run_time += delta
	var swing = sin(run_time * 12.0) * 0.35
	if left_leg:
		left_leg.rotation.x = swing
	if right_leg:
		right_leg.rotation.x = -swing
	if left_arm:
		left_arm.rotation.x = -swing
	if right_arm:
		right_arm.rotation.x = swing

func _input(event):
	if not running:
		return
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

func _handle_swipe(end_position: Vector2):
	var difference = end_position - swipe_start
	if difference.length() < 35.0:
		return
	if abs(difference.x) > abs(difference.y):
		_change_lane(-1 if difference.x < 0.0 else 1)
	elif difference.y < 0.0:
		_jump()

func _change_lane(direction: int):
	lane = clampi(lane + direction, 0, 2)
	target_x = (lane - 1) * LANE_DISTANCE

func _jump():
	if is_on_floor():
		velocity.y = JUMP_FORCE
		jumped.emit()

func _build_player():
	var collision = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.9
	collision.shape = shape
	collision.position.y = 0.95
	add_child(collision)

	var hoodie = StandardMaterial3D.new()
	hoodie.albedo_color = Color(0.82, 0.055, 0.035)
	hoodie.roughness = 0.82
	var hoodie_dark = StandardMaterial3D.new()
	hoodie_dark.albedo_color = Color(0.48, 0.025, 0.018)
	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.39, 0.25)
	skin.roughness = 0.9
	var pants = StandardMaterial3D.new()
	pants.albedo_color = Color(0.055, 0.085, 0.19)
	var shoe_material = StandardMaterial3D.new()
	shoe_material.albedo_color = Color(0.78, 0.055, 0.035)
	var white = StandardMaterial3D.new()
	white.albedo_color = Color(0.93, 0.89, 0.78)
	var hair = StandardMaterial3D.new()
	hair.albedo_color = Color(0.10, 0.065, 0.045)
	var eye_material = StandardMaterial3D.new()
	eye_material.albedo_color = Color(0.045, 0.025, 0.02)

	var torso = MeshInstance3D.new()
	var torso_mesh = CapsuleMesh.new()
	torso_mesh.radius = 0.37
	torso_mesh.height = 1.12
	torso.mesh = torso_mesh
	torso.position = Vector3(0.0, 1.12, 0.0)
	torso.material_override = hoodie
	add_child(torso)

	var hood = MeshInstance3D.new()
	var hood_mesh = SphereMesh.new()
	hood_mesh.radius = 0.34
	hood_mesh.height = 0.42
	hood.mesh = hood_mesh
	hood.position = Vector3(0.0, 1.45, 0.22)
	hood.material_override = hoodie_dark
	add_child(hood)

	var pocket = MeshInstance3D.new()
	var pocket_mesh = BoxMesh.new()
	pocket_mesh.size = Vector3(0.42, 0.20, 0.045)
	pocket.mesh = pocket_mesh
	pocket.position = Vector3(0.0, 0.88, -0.335)
	pocket.material_override = hoodie_dark
	add_child(pocket)

	var head = MeshInstance3D.new()
	var head_mesh = SphereMesh.new()
	head_mesh.radius = 0.34
	head_mesh.height = 0.70
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.98, -0.015)
	head.material_override = skin
	add_child(head)

	var fringe = MeshInstance3D.new()
	var fringe_mesh = SphereMesh.new()
	fringe_mesh.radius = 0.35
	fringe_mesh.height = 0.32
	fringe.mesh = fringe_mesh
	fringe.position = Vector3(0.0, 2.20, 0.015)
	fringe.scale = Vector3(1.0, 0.72, 0.85)
	fringe.material_override = hair
	add_child(fringe)
	for side in [-1.0, 1.0]:
		var eye = MeshInstance3D.new()
		var eye_mesh = SphereMesh.new()
		eye_mesh.radius = 0.075
		eye_mesh.height = 0.10
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.13, 2.02, -0.315)
		eye.material_override = eye_material
		add_child(eye)
		var shoe = MeshInstance3D.new()
		var shoe_mesh = BoxMesh.new()
		shoe_mesh.size = Vector3(0.34, 0.20, 0.48)
		shoe.mesh = shoe_mesh
		shoe.position = Vector3(side * 0.18, 0.13, -0.10)
		shoe.material_override = shoe_material
		add_child(shoe)
		var sole = MeshInstance3D.new()
		var sole_mesh = BoxMesh.new()
		sole_mesh.size = Vector3(0.36, 0.055, 0.49)
		sole.mesh = sole_mesh
		sole.position = Vector3(side * 0.18, 0.045, -0.10)
		sole.material_override = white
		add_child(sole)

	var arm_mesh = CapsuleMesh.new()
	arm_mesh.radius = 0.14
	arm_mesh.height = 0.78
	for side in [-1.0, 1.0]:
		var arm = MeshInstance3D.new()
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 0.43, 1.13, 0.0)
		arm.material_override = hoodie
		add_child(arm)
		if side < 0.0:
			left_arm = arm
		else:
			right_arm = arm

	var leg_mesh = CapsuleMesh.new()
	leg_mesh.radius = 0.16
	leg_mesh.height = 0.78
	for side in [-1.0, 1.0]:
		var leg = MeshInstance3D.new()
		leg.mesh = leg_mesh
		leg.position = Vector3(side * 0.18, 0.43, 0.0)
		leg.material_override = pants
		add_child(leg)
		if side < 0.0:
			left_leg = leg
		else:
			right_leg = leg

func _build_camera():
	var camera = Camera3D.new()
	camera.position = Vector3(0.0, 6.0, 11.0)
	camera.rotation_degrees = Vector3(-25.0, 0.0, 0.0)
	camera.current = true
	camera.far = 180.0
	add_child(camera)
