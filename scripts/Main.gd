extends Node3D

const PLAYER_SCENE = preload("res://scenes/Player.tscn")
const BEAST_SCRIPT = preload("res://scripts/Beast.gd")
const SOUND_SCRIPT = preload("res://scripts/SoundManager.gd")
const TRACK_WIDTH = 13.0
const SEGMENT_LENGTH = 60.0
const SEGMENT_COUNT = 6
const LANE_DISTANCE = 2.5

var player: CharacterBody3D
var beast: Node3D
var sound_manager: Node
var beast_chase_distance = 5.5
var chase_elapsed = 0.0
var catch_sequence = false
var catch_elapsed = 0.0
var track_segments: Array[Node3D] = []
var spawned_items: Array[Area3D] = []
var farthest_track_z = 0.0
var next_spawn_z = -25.0
var game_running = false
var paused = false
var score = 0
var coins = 0
var best_score = 0
var score_label: Label
var coin_label: Label
var overlay: Control
var overlay_title: Label
var overlay_message: Label
var overlay_button: Button
var pause_button: Button

func _ready():
	_load_best_score()
	_build_environment()
	_build_track()
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.position = Vector3(0.0, 0.0, 0.0)
	add_child(player)
	player.crashed.connect(_on_player_crashed)
	player.jumped.connect(_on_player_jumped)
	beast = Node3D.new()
	beast.set_script(BEAST_SCRIPT)
	beast.scale = Vector3(1.15, 1.15, 1.15)
	beast.position = Vector3(0.0, 0.0, player.position.z + beast_chase_distance)
	add_child(beast)
	sound_manager = Node.new()
	sound_manager.set_script(SOUND_SCRIPT)
	add_child(sound_manager)
	player.set_running(false)
	_build_interface()
	_show_overlay("RAIL RUSH 3D", "Swipe left or right to change lanes. Swipe up to jump. Avoid the obstacles and collect gold coins.", "PLAY")

func _process(delta):
	if player == null:
		return
	_recycle_track()
	_cleanup_spawned_items()
	for item in spawned_items:
		if is_instance_valid(item) and item.name == "GoldCoin":
			item.rotation.y += delta * 2.5
	if game_running:
		_spawn_ahead()
		chase_elapsed += delta
		if chase_elapsed < 6.0:
			beast.visible = true
			beast.position.x = lerpf(beast.position.x, player.position.x * 0.72, delta * 3.0)
			beast.position.y = sin(Time.get_ticks_msec() * 0.006) * 0.045
			beast.position.z = player.position.z + beast_chase_distance
		else:
			beast.visible = false
		score = int(maxf(0.0, -player.position.z) * 2.0)
		player.set_run_speed(10.0 + minf(float(score) / 1200.0, 10.0))
		_update_hud()
	elif catch_sequence:
		catch_elapsed += delta
		if catch_elapsed >= 1.15:
			_end_game()

func _build_track():
	track_segments.clear()
	for index in range(SEGMENT_COUNT):
		var segment = _create_track_segment()
		segment.position.z = SEGMENT_LENGTH * (0.5 - float(index))
		add_child(segment)
		track_segments.append(segment)
	farthest_track_z = -SEGMENT_LENGTH * (SEGMENT_COUNT - 1)

func _create_track_segment() -> Node3D:
	var segment = Node3D.new()
	var ground = MeshInstance3D.new()
	var ground_mesh = BoxMesh.new()
	ground_mesh.size = Vector3(26.0, 0.5, SEGMENT_LENGTH)
	ground.mesh = ground_mesh
	ground.position.y = -0.25
	var ground_material = StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.34, 0.55, 0.22)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	segment.add_child(ground)

	var floor_body = StaticBody3D.new()
	var floor_collision = CollisionShape3D.new()
	var floor_shape = BoxShape3D.new()
	floor_shape.size = Vector3(26.0, 0.2, SEGMENT_LENGTH)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.1
	floor_body.add_child(floor_collision)
	segment.add_child(floor_body)

	var rail_material = StandardMaterial3D.new()
	rail_material.albedo_color = Color(0.72, 0.80, 0.88)
	rail_material.metallic = 0.72
	rail_material.roughness = 0.24
	var sleeper_material = StandardMaterial3D.new()
	sleeper_material.albedo_color = Color(0.34, 0.19, 0.105)
	sleeper_material.roughness = 0.94
	var ballast_material = StandardMaterial3D.new()
	ballast_material.albedo_color = Color(0.48, 0.43, 0.34)
	for lane_index in range(3):
		var lane_x = (lane_index - 1) * LANE_DISTANCE
		var ballast = MeshInstance3D.new()
		var ballast_mesh = BoxMesh.new()
		ballast_mesh.size = Vector3(2.35, 0.12, SEGMENT_LENGTH)
		ballast.mesh = ballast_mesh
		ballast.position = Vector3(lane_x, 0.015, 0.0)
		ballast.material_override = ballast_material
		segment.add_child(ballast)
		for side in [-1, 1]:
			var rail = MeshInstance3D.new()
			var rail_mesh = BoxMesh.new()
			rail_mesh.size = Vector3(0.14, 0.19, SEGMENT_LENGTH)
			rail.mesh = rail_mesh
			rail.position = Vector3(lane_x + side * 0.55, 0.13, 0.0)
			rail.material_override = rail_material
			segment.add_child(rail)
			var rail_base = MeshInstance3D.new()
			var base_mesh = BoxMesh.new()
			base_mesh.size = Vector3(0.27, 0.055, SEGMENT_LENGTH)
			rail_base.mesh = base_mesh
			rail_base.position = Vector3(lane_x + side * 0.55, 0.035, 0.0)
			rail_base.material_override = sleeper_material
			segment.add_child(rail_base)
		for sleeper_index in range(30):
			var sleeper = MeshInstance3D.new()
			var sleeper_mesh = BoxMesh.new()
			sleeper_mesh.size = Vector3(2.05, 0.13, 0.38)
			sleeper.mesh = sleeper_mesh
			sleeper.position = Vector3(lane_x, 0.055, SEGMENT_LENGTH * 0.5 - 1.0 - float(sleeper_index) * 2.0)
			sleeper.material_override = sleeper_material
			segment.add_child(sleeper)
	for scenery_z in [-22.0, 0.0, 22.0]:
		_add_tree(segment, -8.0, scenery_z)
		_add_tree(segment, 8.0, scenery_z)
		_add_village_house(segment, -10.0, scenery_z)
		_add_village_house(segment, 10.0, scenery_z)
	_add_train(segment, -5.4, -15.0, Color(0.08, 0.30, 0.20))
	_add_train(segment, 5.4, 15.0, Color(0.58, 0.12, 0.075))
	return segment

func _add_tree(parent: Node3D, x_position: float, z_position: float):
	var trunk = MeshInstance3D.new()
	var trunk_mesh = CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 1.6
	trunk.mesh = trunk_mesh
	trunk.position = Vector3(x_position, 0.8, z_position)
	var trunk_material = StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.30, 0.17, 0.09)
	trunk.material_override = trunk_material
	parent.add_child(trunk)

	var leaves = MeshInstance3D.new()
	var leaves_mesh = SphereMesh.new()
	leaves_mesh.radius = 0.95
	leaves_mesh.height = 1.9
	leaves.mesh = leaves_mesh
	leaves.position = Vector3(x_position, 2.0, z_position)
	var leaves_material = StandardMaterial3D.new()
	leaves_material.albedo_color = Color(0.08, 0.38, 0.18)
	leaves_material.roughness = 1.0
	leaves.material_override = leaves_material
	parent.add_child(leaves)

 
func _add_village_house(parent: Node3D, x_position: float, z_position: float):
	var wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.82, 0.67, 0.47)
	var roof_material = StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.34, 0.16, 0.12)
	var trim_material = StandardMaterial3D.new()
	trim_material.albedo_color = Color(0.22, 0.13, 0.09)
	var window_material = StandardMaterial3D.new()
	window_material.albedo_color = Color(0.22, 0.62, 0.78)
	window_material.metallic = 0.18
	var walls = MeshInstance3D.new()
	var wall_mesh = BoxMesh.new()
	wall_mesh.size = Vector3(3.4, 3.0, 3.0)
	walls.mesh = wall_mesh
	walls.position = Vector3(x_position, 1.5, z_position)
	walls.material_override = wall_material
	parent.add_child(walls)
	var roof = MeshInstance3D.new()
	var roof_mesh = PrismMesh.new()
	roof_mesh.size = Vector3(3.9, 1.35, 3.5)
	roof.mesh = roof_mesh
	roof.position = Vector3(x_position, 3.55, z_position)
	roof.material_override = roof_material
	parent.add_child(roof)
	for side in [-1.0, 1.0]:
		var window = MeshInstance3D.new()
		var window_mesh = BoxMesh.new()
		window_mesh.size = Vector3(0.72, 0.92, 0.08)
		window.mesh = window_mesh
		window.position = Vector3(x_position + side * 0.92, 1.85, z_position - 1.55)
		window.material_override = window_material
		parent.add_child(window)
		for bar_data in [
			[Vector3(0.88, 0.09, 0.12), Vector3(0.0, 0.50, 0.06)],
			[Vector3(0.88, 0.09, 0.12), Vector3(0.0, -0.50, 0.06)],
			[Vector3(0.09, 1.0, 0.12), Vector3(-0.40, 0.0, 0.06)],
			[Vector3(0.09, 1.0, 0.12), Vector3(0.40, 0.0, 0.06)]
		]:
			var frame = MeshInstance3D.new()
			var frame_mesh = BoxMesh.new()
			frame_mesh.size = bar_data[0]
			frame.mesh = frame_mesh
			frame.position = window.position + bar_data[1]
			frame.material_override = trim_material
			parent.add_child(frame)

 
func _add_train(parent: Node3D, x_position: float, z_position: float, train_color: Color):
	var body_material = StandardMaterial3D.new()
	body_material.albedo_color = train_color
	body_material.metallic = 0.22
	body_material.roughness = 0.38
	var dark_material = StandardMaterial3D.new()
	dark_material.albedo_color = Color(0.12, 0.14, 0.16)
	var glass_material = StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.18, 0.55, 0.72)
	glass_material.metallic = 0.25
	var metal_material = StandardMaterial3D.new()
	metal_material.albedo_color = Color(0.72, 0.76, 0.78)
	metal_material.metallic = 0.7
	var engine = Node3D.new()
	engine.position = Vector3(x_position, 0.0, z_position)
	parent.add_child(engine)
	var chassis = MeshInstance3D.new()
	var chassis_mesh = BoxMesh.new()
	chassis_mesh.size = Vector3(2.15, 0.62, 5.2)
	chassis.mesh = chassis_mesh
	chassis.position.y = 0.85
	chassis.material_override = dark_material
	engine.add_child(chassis)
	var boiler = MeshInstance3D.new()
	var boiler_mesh = CylinderMesh.new()
	boiler_mesh.top_radius = 0.68
	boiler_mesh.bottom_radius = 0.78
	boiler_mesh.height = 2.1
	boiler.mesh = boiler_mesh
	boiler.rotation_degrees.x = 90.0
	boiler.position = Vector3(0.0, 1.55, -0.65)
	boiler.material_override = body_material
	engine.add_child(boiler)
	var cabin = MeshInstance3D.new()
	var cabin_mesh = BoxMesh.new()
	cabin_mesh.size = Vector3(1.85, 1.75, 1.55)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 1.75, 1.55)
	cabin.material_override = body_material
	engine.add_child(cabin)
	for side in [-1.0, 1.0]:
		var window = MeshInstance3D.new()
		var window_mesh = BoxMesh.new()
		window_mesh.size = Vector3(0.06, 0.72, 0.78)
		window.mesh = window_mesh
		window.position = Vector3(side * 0.94, 1.95, 1.55)
		window.material_override = glass_material
		engine.add_child(window)
		for wheel_z in [-1.55, 0.0, 1.55]:
			var wheel = MeshInstance3D.new()
			var wheel_mesh = CylinderMesh.new()
			wheel_mesh.top_radius = 0.43
			wheel_mesh.bottom_radius = 0.43
			wheel_mesh.height = 0.22
			wheel.mesh = wheel_mesh
			wheel.rotation_degrees.z = 90.0
			wheel.position = Vector3(side * 1.03, 0.48, wheel_z)
			wheel.material_override = dark_material
			engine.add_child(wheel)
	var chimney = MeshInstance3D.new()
	var chimney_mesh = CylinderMesh.new()
	chimney_mesh.top_radius = 0.22
	chimney_mesh.bottom_radius = 0.32
	chimney_mesh.height = 0.75
	chimney.mesh = chimney_mesh
	chimney.position = Vector3(0.0, 2.45, -1.25)
	chimney.material_override = dark_material
	engine.add_child(chimney)
	var headlight = MeshInstance3D.new()
	var light_mesh = SphereMesh.new()
	light_mesh.radius = 0.20
	headlight.mesh = light_mesh
	headlight.position = Vector3(0.0, 1.5, -1.75)
	headlight.material_override = metal_material
	engine.add_child(headlight)

func _recycle_track():
	for segment in track_segments:
		if player.position.z < segment.position.z - SEGMENT_LENGTH * 0.5 - 5.0:
			segment.position.z = farthest_track_z - SEGMENT_LENGTH * 0.5
			farthest_track_z -= SEGMENT_LENGTH

func _cleanup_spawned_items():
	for item in spawned_items.duplicate():
		if not is_instance_valid(item):
			spawned_items.erase(item)
		elif item.position.z > player.position.z + 25.0:
			spawned_items.erase(item)
			item.queue_free()

func _spawn_ahead():
	while next_spawn_z > player.position.z - 110.0:
		_spawn_row(next_spawn_z)
		next_spawn_z -= 22.0

func _spawn_row(row_z: float):
	var obstacle_lane = randi_range(0, 2)
	_spawn_obstacle(obstacle_lane, row_z)
	var coin_lane = (obstacle_lane + randi_range(1, 2)) % 3
	for index in range(5):
		_spawn_coin(coin_lane, row_z - float(index) * 2.2)

func _spawn_obstacle(lane_index: int, z_position: float):
	var obstacle = Area3D.new()
	obstacle.name = "TrackObstacle"
	obstacle.position = Vector3((lane_index - 1) * LANE_DISTANCE, 0.0, z_position)
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(1.25, 1.45, 1.0)
	collision.shape = shape
	collision.position.y = 0.72
	obstacle.add_child(collision)
	var mesh_instance = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3(1.25, 1.45, 1.0)
	mesh_instance.mesh = mesh
	mesh_instance.position.y = 0.72
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.85, 0.22, 0.12) if randi_range(0, 1) == 0 else Color(0.95, 0.62, 0.08)
	material.metallic = 0.15
	mesh_instance.material_override = material
	obstacle.add_child(mesh_instance)
	obstacle.body_entered.connect(_on_obstacle_body_entered)
	add_child(obstacle)
	spawned_items.append(obstacle)

func _spawn_coin(lane_index: int, z_position: float):
	var coin = Area3D.new()
	coin.name = "GoldCoin"
	coin.position = Vector3((lane_index - 1) * LANE_DISTANCE, 1.0, z_position)
	var collision = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = 0.42
	collision.shape = shape
	coin.add_child(collision)
	var mesh_instance = MeshInstance3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 0.64
	mesh_instance.mesh = mesh
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.72, 0.08)
	material.metallic = 0.65
	material.roughness = 0.25
	mesh_instance.material_override = material
	coin.add_child(mesh_instance)
	coin.body_entered.connect(_on_coin_body_entered.bind(coin))
	add_child(coin)
	spawned_items.append(coin)

func _on_obstacle_body_entered(body: Node3D):
	if body == player and game_running:
		_trigger_beast_attack()

func _on_coin_body_entered(body: Node3D, coin: Area3D):
	if body == player and game_running and is_instance_valid(coin):
		coins += 1
		if sound_manager:
			sound_manager.call("play_coin")
		spawned_items.erase(coin)
		coin.queue_free()
		_update_hud()

func _on_player_jumped():
	if sound_manager and game_running:
		sound_manager.call("play_jump")

func _on_player_crashed():
	if game_running:
		_trigger_beast_attack()

func _trigger_beast_attack():
	if not game_running or catch_sequence:
		return
	game_running = false
	catch_sequence = true
	catch_elapsed = 0.0
	player.set_running(false)
	beast.visible = true
	beast.call("play_attack", player.global_position)

func _end_game():
	game_running = false
	catch_sequence = false
	if sound_manager:
		sound_manager.call("play_crash")
	player.set_running(false)
	if score > best_score:
		best_score = score
		_save_best_score()
	_show_overlay("GAME OVER", "Score: %d     Coins: %d\nBest score: %d" % [score, coins, best_score], "PLAY AGAIN")

func _start_game():
	_reset_world()
	game_running = true
	chase_elapsed = 0.0
	catch_sequence = false
	catch_elapsed = 0.0
	paused = false
	player.reset_runner()
	player.set_running(true)
	overlay.hide()
	pause_button.show()
	_update_hud()

func _pause_game():
	if not game_running:
		return
	game_running = false
	paused = true
	player.set_running(false)
	_show_overlay("PAUSED", "Take a break. Your run is waiting.", "RESUME")
	pause_button.hide()

func _resume_game():
	paused = false
	game_running = true
	player.set_running(true)
	overlay.hide()
	pause_button.show()

func _on_overlay_button_pressed():
	if paused:
		_resume_game()
	else:
		_start_game()

func _reset_world():
	for item in spawned_items:
		if is_instance_valid(item):
			item.queue_free()
	spawned_items.clear()
	for index in range(track_segments.size()):
		track_segments[index].position.z = SEGMENT_LENGTH * (0.5 - float(index))
	farthest_track_z = -SEGMENT_LENGTH * SEGMENT_COUNT
	next_spawn_z = -25.0
	score = 0
	coins = 0
	beast_chase_distance = 5.5
	chase_elapsed = 0.0
	catch_sequence = false
	catch_elapsed = 0.0
	if beast:
		beast.visible = true
		beast.position = Vector3(0.0, 0.0, player.position.z + beast_chase_distance)

func _build_interface():
	var layer = CanvasLayer.new()
	add_child(layer)
	var ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var screen_size = get_viewport().get_visible_rect().size
	layer.add_child(ui)

	score_label = Label.new()
	score_label.position = Vector2(24.0, 22.0)
	score_label.size = Vector2(260.0, 55.0)
	score_label.add_theme_font_size_override("font_size", 30)
	score_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	ui.add_child(score_label)

	coin_label = Label.new()
	coin_label.position = Vector2(screen_size.x - 245.0, 22.0)
	coin_label.size = Vector2(220.0, 55.0)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coin_label.add_theme_font_size_override("font_size", 28)
	coin_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.12))
	ui.add_child(coin_label)

	pause_button = Button.new()
	pause_button.text = "PAUSE"
	pause_button.position = Vector2((screen_size.x - 140.0) * 0.5, 25.0)
	pause_button.size = Vector2(140.0, 54.0)
	pause_button.add_theme_font_size_override("font_size", 22)
	_style_game_button(pause_button, Color(0.08, 0.20, 0.31), Color(0.12, 0.34, 0.47))
	pause_button.pressed.connect(_pause_game)
	ui.add_child(pause_button)
	pause_button.hide()

	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(overlay)
	var shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.055, 0.105, 0.90)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)
	var accent_line = ColorRect.new()
	accent_line.position = Vector2(55.0, screen_size.y * 0.265)
	accent_line.size = Vector2(screen_size.x - 110.0, 5.0)
	accent_line.color = Color(1.0, 0.72, 0.16)
	accent_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(accent_line)

	overlay_title = Label.new()
	overlay_title.position = Vector2(30.0, screen_size.y * 0.28)
	overlay_title.size = Vector2(screen_size.x - 60.0, 90.0)
	overlay_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_size_override("font_size", 48)
	overlay_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.16))
	overlay_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	overlay_title.add_theme_constant_override("shadow_offset_x", 2)
	overlay_title.add_theme_constant_override("shadow_offset_y", 3)
	overlay.add_child(overlay_title)

	overlay_message = Label.new()
	overlay_message.position = Vector2(45.0, screen_size.y * 0.39)
	overlay_message.size = Vector2(screen_size.x - 90.0, 190.0)
	overlay_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_message.add_theme_font_size_override("font_size", 25)
	overlay_message.add_theme_color_override("font_color", Color(0.9, 0.93, 1.0))
	overlay.add_child(overlay_message)

	overlay_button = Button.new()
	overlay_button.position = Vector2((screen_size.x - 350.0) * 0.5, screen_size.y * 0.62)
	overlay_button.size = Vector2(350.0, 90.0)
	overlay_button.add_theme_font_size_override("font_size", 30)
	_style_game_button(overlay_button, Color(0.88, 0.35, 0.055), Color(1.0, 0.55, 0.08))
	overlay_button.pressed.connect(_on_overlay_button_pressed)
	overlay.add_child(overlay_button)


func _style_game_button(button: Button, base_color: Color, hover_color: Color):
	var normal = StyleBoxFlat.new()
	normal.bg_color = base_color
	normal.corner_radius_top_left = 18
	normal.corner_radius_top_right = 18
	normal.corner_radius_bottom_left = 18
	normal.corner_radius_bottom_right = 18
	normal.border_width_bottom = 4
	normal.border_color = Color(0.12, 0.10, 0.08, 0.75)
	var hover = normal.duplicate() as StyleBoxFlat
	hover.bg_color = hover_color
	var pressed = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = base_color.darkened(0.22)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color(1.0, 0.97, 0.86))
	button.add_theme_color_override("font_hover_color", Color.WHITE)

func _show_overlay(title_text: String, message_text: String, button_text: String):
	overlay_title.text = title_text
	overlay_message.text = message_text
	overlay_button.text = button_text
	overlay.show()

func _update_hud():
	if score_label:
		score_label.text = "SCORE  %d" % score
	if coin_label:
		coin_label.text = "COINS  %d" % coins

func _load_best_score():
	var save = ConfigFile.new()
	if save.load("user://rail_rush_save.cfg") == OK:
		best_score = int(save.get_value("game", "best_score", 0))

func _save_best_score():
	var save = ConfigFile.new()
	save.set_value("game", "best_score", best_score)
	save.save("user://rail_rush_save.cfg")

func _build_environment():
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)
	var world = WorldEnvironment.new()
	var environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.35, 0.65, 0.95)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.85, 1.0)
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_strength = 0.8
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.48, 0.62, 0.82)
	environment.fog_density = 0.006
	world.environment = environment
	add_child(world)
