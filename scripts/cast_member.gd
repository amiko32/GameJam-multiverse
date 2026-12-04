extends Node3D
## Jointed figures of the console. Local forward is -Z, like the playable mage.
const Art = preload("res://scripts/art.gd")
const Cut = preload("res://scripts/costume_mesh.gd")
const LINEN = preload("res://assets/textures/mage-linen.png")

enum Role { ILYA, OWNER }
const COATS := ["#aa5938", "#64817c"]
var role: Role
var torso := Node3D.new()
var head := Node3D.new()
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var mouth: Node3D
var brows: Array[Node3D] = []
var eyes: Array[Node3D] = []

static func make(parent: Node3D, kind: Role, height: float) -> Node3D:
	var actor := new()
	actor.role = kind
	parent.add_child(actor)
	actor.scale = Vector3.ONE * height / 1.90
	actor._model()
	return actor

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var part := Node3D.new()
	parent.add_child(part)
	part.position = at
	return part

func _model() -> void:
	var brass := Art.material(Color("#bf9764"), 0, 0.24)
	var coat := Art.textured(LINEN, Color(COATS[role]))
	coat.set_shader_parameter("texture_mix", 0.24)
	var dark := Art.material(Color("#29303a"))
	var hide := Art.material(Color("#744b3e"))
	var skin := Art.material(Color("#dfaa87") if role == Role.ILYA else Color("#e7bc96"))
	add_child(torso)
	torso.position.y = 0.70
	torso.add_child(head)
	head.position.y = 0.78
	for side in [-1, 1]:
		var leg := joint(self, Vector3(side * 0.145, 0.73, 0))
		legs.append(leg)
		Art.cylinder(leg, Vector3(0, -0.27, 0), 0.113, 0.085, 0.54, dark, 8)
		Cut.profile(leg, Vector3.ZERO, [
			Vector4(0.115, 0.174, -0.704, -0.045), Vector4(0.117, 0.171, -0.647, -0.046),
			Vector4(0.098, 0.104, -0.575, -0.008), Vector4(0.102, 0.108, -0.477, 0.0)
		], 8, hide)
		var arm := joint(torso, Vector3(side * 0.30, 0.56, 0))
		arms.append(arm)
		Art.cylinder(arm, Vector3(0, -0.13, 0), 0.135, 0.098, 0.33, coat, 8)
		Art.strut(arm, Vector3(0, -0.25, 0), Vector3(0, -0.42, -0.11), 0.141, coat)
		var hand := Art.orb(arm, Vector3(0, -0.455, -0.115), 0.10, skin, 8)
		hand.scale = Vector3(0.77, 1.17, 0.85)
	Cut.profile(torso, Vector3.ZERO, [
		Vector4(0.294, 0.207, -0.038, 0.008), Vector4(0.269, 0.184, 0.20, 0.02),
		Vector4(0.351, 0.217, 0.51, 0.025), Vector4(0.257, 0.17, 0.60, 0.015)
	], 8, coat)
	_human(coat, skin, dark, hide, brass)

func _human(coat: Material, skin: Material, dark: Material, hide: Material, brass: Material) -> void:
	var hair := Art.material(Color("#4b3935") if role == Role.ILYA else Color("#b1ada3"))
	Art.cylinder(torso, Vector3(0, 0.65, 0.014), 0.094, 0.11, 0.16, skin, 8)
	Cut.profile(head, Vector3.ZERO, [
		Vector4(0.137, 0.14, -0.16, -0.035), Vector4(0.201, 0.184, -0.078, -0.015),
		Vector4(0.233, 0.221, 0.087, 0.0), Vector4(0.218, 0.201, 0.214, 0.028),
		Vector4(0.151, 0.148, 0.268, 0.039)
	], 8, skin)
	Cut.profile(head, Vector3.ZERO, [
		Vector4(0.241, 0.234, 0.154, 0.012), Vector4(0.238, 0.225, 0.229, 0.022),
		Vector4(0.183, 0.175, 0.292, 0.039), Vector4(0.074, 0.078, 0.311, 0.049)
	], 8, hair, [-0.035, -0.069, -0.095, -0.113, -0.106, -0.085, -0.046, 0.013])
	for side in [-1, 1]:
		Art.orb(head, Vector3(side * 0.211, 0.038, 0.003), 0.049, skin, 8).scale = Vector3(0.66, 1.23, 0.72)
		eyes.append(Art.box(head, Vector3(side * 0.087, 0.071, -0.201), Vector3(0.038, 0.047, 0.02), dark))
		brows.append(Art.box(head, Vector3(side * 0.092, 0.121, -0.204), Vector3(0.085, 0.021, 0.021), hair))
	Art.orb(head, Vector3(0, 0.018, -0.201), 0.044, skin, 6).scale = Vector3(0.70, 1.0, 1.10)
	mouth = Art.orb(head, Vector3(0, -0.071, -0.186), 0.045, hide, 8)
	mouth.scale = Vector3(1.0, 0.22, 0.32)
	if role == Role.ILYA:
		# The hood rests on his back while he is still outside the console.
		Art.orb(torso, Vector3(0, 0.51, 0.19), 0.239, coat, 9).scale = Vector3(1.0, 0.85, 0.54)
		Art.strut(torso, Vector3(0, 0.55, -0.166), Vector3(0, 0.005, -0.183), 0.018, brass)
		for side in [-1, 1]:
			Art.strut(torso, Vector3(side * 0.18, 0.19, -0.145), Vector3(side * 0.116, 0.09, -0.181), 0.023, dark)
	else:
		var apron := Art.material(Color("#4f6165"))
		Cut.profile(torso, Vector3(0, 0.05, -0.024), [
			Vector4(0.304, 0.204, -0.11, 0.008), Vector4(0.282, 0.19, 0.21, 0.007)
		], 8, apron)
		Art.box(torso,Vector3(0,0.37,-0.182),Vector3(0.35,0.29,0.04),apron)
		for side in [-1,1]:
			Art.strut(torso, Vector3(side*0.14,0.45,-0.19), Vector3(side*0.17,0.59,-0.09), 0.042, hide)
			var rim := Art.ring(head,Vector3(side*0.092,0.073,-0.213),0.067,0.013,brass)
			rim.rotation.x = PI * 0.5
		Art.box(head,Vector3(0,0.075,-0.217),Vector3(0.07,0.014,0.014),brass)
		Art.box(torso,Vector3(-0.073,0.333,-0.21),Vector3(0.147,0.091,0.021),hide)
		Art.strut(torso,Vector3(-0.080,0.37,-0.214),Vector3(-0.11,0.436,-0.216),0.020,brass)
		var grip := Art.material(Color("#de9951"))
		var steel := Art.material(Color("#c6c2a9"),0.20,0.55)
		Art.strut(arms[1], Vector3(0,-0.426,-0.118), Vector3(0,-0.58,-0.118), 0.079, grip)
		Art.strut(arms[1], Vector3(0,-0.573,-0.118), Vector3(0,-0.78,-0.118), 0.029, steel)

func pose(t: float, stride: float, reach: float, recoil: float, gaze := 0.0) -> void:
	var gait := sin(t * 8.2) * stride
	torso.position.y = 0.70 + absf(gait) * 0.035 + sin(t * 2.5) * 0.009 - recoil * 0.07
	torso.rotation.x = -0.10 * stride + recoil * 0.33
	head.rotation.y = gaze + sin(t * 1.5) * 0.047
	head.rotation.x = -recoil * 0.25 + sin(t * 2.1) * 0.024
	for i in 2:
		var side := 1.0 if i == 1 else -1.0
		legs[i].rotation.x = side * gait * 0.56
		arms[i].rotation.x = -side * gait * 0.51 + (reach * 1.48 if i == 1 else recoil * 0.85)
		arms[i].rotation.z = side * (0.08 + recoil * 0.40 + (0.25 * reach if i == 1 else 0.0))
	if mouth:
		mouth.scale.y = 0.22 + 0.60 * recoil + 0.12 * reach * absf(sin(t * 5.4))
		for i in eyes.size():
			eyes[i].scale.y = 0.18 if fmod(t + 0.3, 3.4) < 0.10 else 1.0
			brows[i].position.y = 0.121 + recoil * 0.035
			brows[i].rotation.z = (0.09 + reach * 0.11 - recoil * 0.34) * (1 if i == 0 else -1)
