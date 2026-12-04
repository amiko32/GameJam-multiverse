extends CharacterBody3D

const Art = preload("res://scripts/art.gd")
const Cut = preload("res://scripts/costume_mesh.gd")
const MAGE_LINEN = preload("res://assets/textures/mage-linen.png")
const CYAN := Color("#73f3df")

var max_health := 100.0
var health := 100.0
var cast_wait := 0.0
var seal_wait := 0.0
var dash_wait := 0.0
var dash_time := 0.0
var guard_time := 0.0
var dash_direction := Vector3.FORWARD
var facing := Vector3.FORWARD
var clock := 0.0
var strike_time := 0.0
var rig: Node3D
var mantle: Node3D
var hand: Node3D
var legs: Array[Node3D] = []
var staff_crystal: Node3D
var aim_ring: Node3D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.45
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.76
	add_child(shape)
	_build_model()

func dash_recharge() -> float:
	return 1.38

func seal_recharge() -> float:
	return 4.0

func cast_recharge() -> float:
	return 0.36

func bolt_damage() -> float:
	return 14.0

func move_speed() -> float:
	return 6.15

func restore() -> void:
	health = max_health
	cast_wait = 0.0
	dash_wait = 0.0
	dash_time = 0.0
	seal_wait = 0.0
	guard_time = 0.85
	velocity = Vector3.ZERO

func move(delta: float, input: Vector2, target: Vector3) -> void:
	clock += delta
	cast_wait = maxf(0, cast_wait - delta)
	seal_wait = maxf(0, seal_wait - delta)
	dash_wait = maxf(0, dash_wait - delta)
	dash_time = maxf(0, dash_time - delta)
	guard_time = maxf(0, guard_time - delta)
	strike_time = maxf(0, strike_time - delta)
	var aim := target - global_position
	aim.y = 0.0
	if aim.length_squared() > 0.18:
		facing = aim.normalized()
	velocity = Vector3(input.x, 0, input.y) * move_speed()
	if dash_time > 0.0:
		velocity = dash_direction * 19.0
	move_and_slide()
	_pose(delta, velocity.length())

func idle(delta: float, animate := true) -> void:
	aim_ring.visible = false
	if animate:
		clock += delta
		_pose(delta, 0.0)

func start_dash(input: Vector2) -> bool:
	if dash_wait > 0.0:
		return false
	dash_direction = Vector3(input.x, 0, input.y).normalized() if input.length_squared() > 0.05 else facing
	dash_wait = dash_recharge()
	dash_time = 0.19
	guard_time = dash_time + 0.06
	return true

func take_hit(amount: float) -> bool:
	if guard_time > 0.0:
		return false
	health = maxf(0, health - amount)
	guard_time = 0.48
	return true

func muzzle() -> Vector3:
	return global_position + Vector3.UP * 0.67 + facing * 0.61

func _pose(delta: float, pace: float) -> void:
	var smooth := 1.0 - exp(-19.0 * delta)
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-facing.x, -facing.z), smooth)
	rig.position.y = sin(clock * (13.0 if pace > 1.0 else 3.2)) * (0.056 if pace > 1.0 else 0.028)
	mantle.rotation.x = lerpf(mantle.rotation.x, -minf(pace * 0.03, 0.32), smooth)
	rig.rotation.x = lerpf(rig.rotation.x, -0.30 if dash_time > 0.0 else 0.0, smooth)
	for i in legs.size():
		var point := sin(clock * 13.0 + PI * i) * minf(pace * 0.11, 0.65)
		legs[i].rotation.x = lerpf(legs[i].rotation.x, point, smooth)
	hand.rotation.x = -strike_time * 4.5

	rig.visible = guard_time <= 0.0 or dash_time > 0.0 or fmod(clock, 0.13) > 0.037

func _build_model() -> void:
	rig = Node3D.new()
	add_child(rig)
	var fabric := Art.textured(MAGE_LINEN, Color("#437e85"), 0.93)
	fabric.set_shader_parameter("texture_mix", 0.22)
	var hem := Art.textured(MAGE_LINEN, Color("#384953"), 0.94)
	hem.set_shader_parameter("texture_mix", 0.18)
	var brass := Art.material(Color("#bd9157"), 0.0, 0.34)
	var blackened_metal := Art.material(Color("#2d333d"), 0, 0.17)
	var glow := Art.material(CYAN, 0.92)
	var bone := Art.material(Color("#dfd2b2"))
	mantle = Node3D.new()
	mantle.position.y = 0.91
	rig.add_child(mantle)
	# The raised hem leaves the heels and their spurs visible.
	Cut.profile(mantle, Vector3.ZERO, [
		Vector4(0.519, 0.377, -0.708, 0.076), Vector4(0.432, 0.312, -0.416, 0.062),
		Vector4(0.279, 0.208, 0.014, 0.022), Vector4(0.339, 0.247, 0.273, 0.024)
	], 10, fabric, [0.164, 0.045, 0.015, -0.016, -0.034, 0.015, -0.004, 0.036, 0.091, 0.241])
	Cut.profile(rig, Vector3.ZERO, [
		Vector4(0.299, 0.222, 0.897, 0.022), Vector4(0.295, 0.222, 0.965, 0.021)
	], 10, blackened_metal)
	Art.box(rig, Vector3(0.108, 0.934, -0.174), Vector3(0.095, 0.061, 0.035), brass)
	Cut.profile(rig, Vector3.ZERO, [
		Vector4(0.473, 0.343, 1.025, 0.026), Vector4(0.421, 0.284, 1.208, 0.032),
		Vector4(0.259, 0.209, 1.283, 0.028)
	], 10, hem, [0.075, 0.028, -0.116, -0.152, -0.17, -0.188, -0.115, -0.074, 0.008, -0.069])
	# A folded hood slopes towards the nape. The dark lining follows the opening.
	Cut.profile(rig, Vector3.ZERO, [
		Vector4(0.331, 0.287, 1.249, 0.031), Vector4(0.344, 0.309, 1.518, 0.024),
		Vector4(0.282, 0.277, 1.712, 0.045), Vector4(0.157, 0.152, 1.817, 0.111),
		Vector4(0.047, 0.052, 1.837, 0.191)
	], 10, fabric)
	var opening := Art.orb(rig, Vector3(0, 1.481, -0.230), 0.245, blackened_metal, 10)
	opening.scale = Vector3(0.95, 1.04, 0.48)
	Cut.profile(rig, Vector3(0, 1.49, -0.284), [
		Vector4(0.084, 0.056, -0.159, -0.010), Vector4(0.119, 0.069, -0.096, -0.015),
		Vector4(0.176, 0.089, -0.016, -0.006), Vector4(0.170, 0.086, 0.10, -0.010),
		Vector4(0.122, 0.068, 0.143, 0.004)
	], 8, bone)
	for side in [-1, 1]:
		var socket := Art.orb(rig, Vector3(0.078 * side, 1.516, -0.368), 0.066, blackened_metal, 8)
		socket.scale = Vector3(1.06, 0.66, 0.24)
		socket.rotation.z = side * 0.16
		Art.box(rig, Vector3(0.079 * side, 1.515, -0.383), Vector3(0.036, 0.021, 0.009), glow)
	Art.crystal(rig, Vector3(0, 1.459, -0.374), 0.027, 0.058, blackened_metal, 3)
	for i in [-1, 0, 1]:
		Art.box(rig, Vector3(i * 0.036, 1.365, -0.355), Vector3(0.009, 0.047, 0.012), blackened_metal)
	Art.strut(rig, Vector3(-0.33, 1.10, -0.066), Vector3(-0.386, 0.83, -0.083), 0.157, fabric)
	Art.orb(rig, Vector3(-0.381, 0.764, -0.104), 0.079, bone, 8).scale = Vector3(0.74, 1.03, 0.85)
	Art.strut(rig, Vector3(-0.218, 1.233, -0.138), Vector3(-0.021, 1.133, -0.259), 0.033, brass)
	var soul_seal := Art.crystal(rig, Vector3(-0.021, 1.123, -0.266), 0.059, 0.144, glow, 4)
	soul_seal.rotation.z = 0.18
	for side in [-1, 1]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.19, 0.55, 0)
		rig.add_child(leg)
		legs.append(leg)
		Art.cylinder(leg, Vector3(0, -0.192, 0), 0.085, 0.067, 0.405, blackened_metal, 7)
		Art.box(leg, Vector3(0, -0.45, -0.053), Vector3(0.20, 0.21, 0.31), blackened_metal)
	hand = Node3D.new()
	hand.position = Vector3(0.43, 0.97, -0.13)
	rig.add_child(hand)
	Art.cylinder(hand, Vector3(0.04, 0.05, -0.17), 0.095, 0.13, 0.40, fabric, 7).rotation.x = PI / 2.7
	Art.orb(hand, Vector3(0.04, 0.07, -0.35), 0.10, brass)
	Art.strut(hand, Vector3(0.042, -0.83, -0.36), Vector3(0.069, 0.48, -0.39), 0.043, brass)
	Art.cylinder(hand, Vector3(0.058, 0.023, -0.365), 0.036, 0.038, 0.22, blackened_metal, 8)
	for side in [-1, 1]:
		var bend := Vector3(0.064 + side * 0.129, 0.587, -0.39)
		var tip := Vector3(0.064 + side * (0.082 if side < 0 else 0.048), 0.716 if side < 0 else 0.685, -0.39)
		Art.strut(hand, Vector3(0.064, 0.417, -0.39), bend, 0.043, brass)
		Art.strut(hand, bend, tip, 0.036, brass)
	staff_crystal = Art.crystal(hand, Vector3(0.063, 0.583, -0.39), 0.069, 0.212, glow, 4)
	var disk := Art.material(Color(0.03, 0.035, 0.055, 0.68), 0, 0, true)
	Art.cylinder(self, Vector3(0, 0.008, 0), 0.55, 0.55, 0.014, disk, 24)
	Art.ring(self, Vector3(0, 0.028, 0), 0.52, 0.035, glow)
	aim_ring = Art.ring(self, Vector3(0, 0.04, 0), 0.21, 0.04, glow)
	aim_ring.visible = false
