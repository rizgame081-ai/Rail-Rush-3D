extends Node3D

const PLAYER_SCENE = preload("res://scenes/Player.tscn")

func _ready():
	_build_track()
	_build_environment()
	var player = PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 0.0, 0.0)
	add_child(player)

func _build_track():
	var ground = MeshInstance3D.new()
	var ground_mesh = BoxMesh.new()
	ground_mesh.size = Vector3(9.0, 0.5, 120.0)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.5, -45.0)
	var ground_material = StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.18, 0.20, 0.23)
	ground.material_override = ground_material
	add_child(ground)

	# Invisible physical floor: the visible ground mesh alone has no collision.
	var track_floor = StaticBody3D.new()
	var floor_collision = CollisionShape3D.new()
	var floor_shape = BoxShape3D.new()
	floor_shape.size = Vector3(9.0, 0.2, 120.0)
	floor_collision.shape = floor_shape
	track_floor.position = Vector3(0.0, -0.08, -45.0)
	track_floor.add_child(floor_collision)
	add_child(track_floor)

	for lane_index in range(3):
		var lane_x = (lane_index - 1) * 2.5
		for side in [-1, 1]:
			var rail = MeshInstance3D.new()
			var rail_mesh = BoxMesh.new()
			rail_mesh.size = Vector3(0.16, 0.16, 120.0)
			rail.mesh = rail_mesh
			rail.position = Vector3(lane_x + side * 0.55, 0.05, -45.0)
			var rail_material = StandardMaterial3D.new()
			rail_material.albedo_color = Color(0.75, 0.78, 0.82)
			rail.material_override = rail_material
			add_child(rail)

		for sleeper_index in range(48):
			var sleeper = MeshInstance3D.new()
			var sleeper_mesh = BoxMesh.new()
			sleeper_mesh.size = Vector3(1.5, 0.12, 0.35)
			sleeper.mesh = sleeper_mesh
			sleeper.position = Vector3(lane_x, -0.05, -sleeper_index * 2.5)
			var sleeper_material = StandardMaterial3D.new()
			sleeper_material.albedo_color = Color(0.38, 0.22, 0.12)
			sleeper.material_override = sleeper_material
			add_child(sleeper)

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
