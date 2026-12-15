extends Node3D

var run_time = 0.0
var leg_nodes: Array[MeshInstance3D] = []
var arm_nodes: Array[MeshInstance3D] = []
var jaw: MeshInstance3D
var attack_active = false
var attack_time = 0.0

func _ready():
	_build_beast()

func _process(delta):
	run_time += delta
	var swing = sin(run_time * 13.0) * 0.32
	for index in range(leg_nodes.size()):
		leg_nodes[index].rotation.x = swing if index % 2 == 0 else -swing
	for index in range(arm_nodes.size()):
		arm_nodes[index].rotation.x = -swing if index % 2 == 0 else swing
	if jaw:
		jaw.position.y = 1.18 + sin(run_time * 5.0) * 0.035
	if attack_active:
		attack_time += delta
		if attack_time > 1.1:
			attack_active = false

func _material(color: Color, metallic := 0.0, emission := Color.BLACK) -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.48
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 1.8
	return material

func _part(mesh: Mesh, location: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var instance = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = location
	instance.material_override = material
	if parent == null:
		add_child(instance)
	else:
		parent.add_child(instance)
	return instance

func _capsule(radius: float, height: float, location: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return _part(mesh, location, material, parent)

func _build_beast():
	var hide_material = _material(Color(0.075, 0.045, 0.055))
	var armor_material = _material(Color(0.22, 0.075, 0.055), 0.25)
	var horn_material = _material(Color(0.72, 0.62, 0.42), 0.15)
	var eye_material = _material(Color(1.0, 0.035, 0.015), 0.0, Color(1.0, 0.015, 0.005))
	var tooth_material = _material(Color(0.95, 0.86, 0.66))
	_capsule(0.62, 1.55, Vector3(0, 1.25, 0), hide_material)
	_capsule(0.48, 0.72, Vector3(0, 2.0, -0.08), armor_material)
	var head = _capsule(0.48, 0.72, Vector3(0, 2.45, -0.42), hide_material)
	head.scale = Vector3(1.0, 0.9, 0.85)
	var muzzle = SphereMesh.new()
	muzzle.radius = 0.34
	muzzle.height = 0.48
	_part(muzzle, Vector3(0, 2.2, -0.82), armor_material)
	for side in [-1.0, 1.0]:
		var eye = SphereMesh.new()
		eye.radius = 0.105
		eye.height = 0.18
		_part(eye, Vector3(side * 0.23, 2.48, -0.79), eye_material)
		var horn = CylinderMesh.new()
		horn.bottom_radius = 0.16
		horn.top_radius = 0.015
		horn.height = 0.72
		var horn_node = _part(horn, Vector3(side * 0.31, 2.95, -0.32), horn_material)
		horn_node.rotation.z = side * -0.38
		var ear = CylinderMesh.new()
		ear.bottom_radius = 0.18
		ear.top_radius = 0.02
		ear.height = 0.42
		var ear_node = _part(ear, Vector3(side * 0.48, 2.72, -0.22), hide_material)
		ear_node.rotation.z = side * -1.0
		var fang = CylinderMesh.new()
		fang.bottom_radius = 0.075
		fang.top_radius = 0.0
		fang.height = 0.28
		var fang_node = _part(fang, Vector3(side * 0.19, 2.04, -0.98), tooth_material)
		fang_node.rotation_degrees.x = 180.0
		var arm = _capsule(0.19, 1.0, Vector3(side * 0.72, 1.55, -0.05), hide_material)
		arm.rotation.z = side * -0.42
		arm_nodes.append(arm)
		var claw = _capsule(0.11, 0.42, Vector3(side * 0.82, 1.08, -0.12), horn_material)
		claw.rotation.z = side * -0.2
		var leg = _capsule(0.22, 0.82, Vector3(side * 0.34, 0.48, 0.08), armor_material)
		leg_nodes.append(leg)
		var foot = BoxMesh.new()
		foot.size = Vector3(0.48, 0.2, 0.62)
		_part(foot, Vector3(side * 0.34, 0.12, -0.1), hide_material)
	for spine_index in range(5):
		var spine = CylinderMesh.new()
		spine.bottom_radius = 0.17
		spine.top_radius = 0.0
		spine.height = 0.52
		var spike = _part(spine, Vector3(0, 2.0 - float(spine_index) * 0.25, 0.35 + float(spine_index) * 0.18), horn_material)
		spike.rotation_degrees.x = -90.0
	var tail = _capsule(0.12, 1.35, Vector3(0, 1.25, 0.82), hide_material)
	tail.rotation.x = -0.9
	jaw = _capsule(0.25, 0.38, Vector3(0, 1.18, -0.72), hide_material)
	var glow = OmniLight3D.new()
	glow.position = Vector3(0, 2.42, -0.82)
	glow.light_color = Color(1.0, 0.035, 0.015)
	glow.light_energy = 1.4
	glow.omni_range = 4.5
	add_child(glow)


func play_attack(player_position: Vector3):
	visible = true
	attack_active = true
	attack_time = 0.0
	var attack_tween = create_tween()
	attack_tween.set_parallel(true)
	attack_tween.tween_property(self, "position", player_position + Vector3(0.0, 0.0, 1.0), 0.78).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	if arm_nodes.size() >= 2:
		attack_tween.tween_property(arm_nodes[0], "rotation", Vector3(-1.65, 0.0, 0.42), 0.24)
		attack_tween.tween_property(arm_nodes[1], "rotation", Vector3(-1.65, 0.0, -0.42), 0.24)
	if jaw:
		attack_tween.tween_property(jaw, "scale", Vector3(1.0, 1.65, 1.0), 0.25)
	var recovery = create_tween()
	recovery.tween_interval(0.82)
	if arm_nodes.size() >= 2:
		recovery.tween_property(arm_nodes[0], "rotation", Vector3.ZERO, 0.28)
		recovery.parallel().tween_property(arm_nodes[1], "rotation", Vector3.ZERO, 0.28)
	if jaw:
		recovery.parallel().tween_property(jaw, "scale", Vector3.ONE, 0.28)
