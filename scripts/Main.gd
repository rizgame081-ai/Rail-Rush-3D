extends Node3D

const PLAYER_SCENE = preload("res://scenes/Player.tscn")
const TRACK_WIDTH = 9.0
const SEGMENT_LENGTH = 60.0
const SEGMENT_COUNT = 6

var player: CharacterBody3D
var track_segments: Array[Node3D] = []
var farthest_track_z = 0.0

func _ready():
	_build_environment()
	_build_track()
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 0.0, 0.0)
	add_child(player)

func _process(_delta):
	_recycle_track()

func _build_track():
	track_segments.clear()
	for index in range(SEGMENT_COUNT):
		var segment = _create_track_segment()
		segment.position.z = -SEGMENT_LENGTH * (float(index) + 0.5)
		add_child(segment)
		track_segments.append(segment)
	farthest_track_z = -SEGMENT_LENGTH * SEGMENT_COUNT

func _create_track_segment() -> Node3D:
	var segment = Node3D.new()

	# One continuous running surface keeps all three lanes connected.
	var ground = MeshInstance3D.new()
	var ground_mesh = BoxMesh.new()
	ground_mesh.size = Vector3(TRACK_WIDTH, 0.5, SEGMENT_LENGTH)
	ground.mesh = ground_mesh
	ground.position.y = -0.25
	var ground_material = StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.18, 0.20, 0.23)
	ground_material.roughness = 0.9
	ground.material_override = ground_material
	segment.add_child(ground)

	var floor_body = StaticBody3D.new()
	var floor_collision = CollisionShape3D.new()
	var floor_shape = BoxShape3D.new()
	floor_shape.size = Vector3(TRACK_WIDTH, 0.2, SEGMENT_LENGTH)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.1
	floor_body.add_child(floor_collision)
	segment.add_child(floor_body)

	# Three clearly marked lanes. Rails and sleepers are decorative;
	# the continuous floor beneath them is the actual running surface.
	var rail_material = StandardMaterial3D.new()
	rail_material.albedo_color = Color(0.72, 0.76, 0.82)
	var sleeper_material = StandardMaterial3D.new()
	sleeper_material.albedo_color = Color(0.38, 0.22, 0.12)

	for lane_index in range(3):
		var lane_x = (lane_index - 1) * 2.5
		for side in [-1, 1]:
			var rail = MeshInstance3D.new()
			var rail_mesh = BoxMesh.new()
			rail_mesh.size = Vector3(0.12, 0.12, SEGMENT_LENGTH)
			rail.mesh = rail_mesh
			rail.position = Vector3(lane_x + side * 0.55, 0.08, 0.0)
			rail.material_override = rail_material
			segment.add_child(rail)

		for sleeper_index in range(24):
			var sleeper = MeshInstance3D.new()
			var sleeper_mesh = BoxMesh.new()
			sleeper_mesh.size = Vector3(1.55, 0.10, 0.32)
			sleeper.mesh = sleeper_mesh
			sleeper.position = Vector3(lane_x, 0.035, SEGMENT_LENGTH * 0.5 - 2.5 - float(sleeper_index) * 2.5)
			sleeper.material_override = sleeper_material
			segment.add_child(sleeper)

	return segment

func _recycle_track():
	if player == null:
		return
	for segment in track_segments:
		if player.global_position.z < segment.global_position.z - SEGMENT_LENGTH * 0.5 - 5.0:
			segment.position.z = farthest_track_z - SEGMENT_LENGTH * 0.5
			farthest_track_z -= SEGMENT_LENGTH

func _build_environment():
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	sun.light_energy = 1.2
	add_child(sun)

	var world = WorldEnvironment.new()
	var environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.35, 0.65, 0.95)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.85, 1.0)
	environment.ambient_light_energy = 0.7
	world.environment = environment
	add_child(world)
