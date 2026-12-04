extends Node3D

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/codex_data.gd")

const HALF_GAP := 2.56
const WALL_X := 10.45

var center_gate := StaticBody3D.new()
var leaves: Array[Node3D] = []
var lamps: Array[MeshInstance3D] = []
var reflections: Array[Node3D] = []
var remaining := 3
var opened := 0.0
var time := 0.0
var dark: Material
var rail: Material
var trim: Material
var light: Material
var glass_off: Material

func setup(room: int, center: Vector3) -> void:
	global_position = center
	var color := Data.tint(room)
	dark = Art.material(Color("#313540") if room != 3 else Color("#533430"), 0.0, 0.27)
	rail = Art.material([Color("#758d87"), Color("#68668a"), Color("#e4d8bb"),
			Color("#a66d4d"), Color("#a6acb1"), Color("#a38465")][room], 0.0, 0.28)
	trim = Art.material(color, 0.25)
	glass_off = Art.material(Color("#4d4b41"), 0.0, 0.25)
	light = Art.material(color.lerp(Color("#bbf9cf"),0.66), 1.8)
	var wing := StaticBody3D.new()
	wing.collision_mask = 0
	add_child(wing)
	center_gate.collision_mask = 0
	add_child(center_gate)
	Art.collider(center_gate, Vector3.UP*0.57, Vector3(HALF_GAP*2.0,1.14,0.36))
	for side: int in [-1, 1]:
		var span := WALL_X - HALF_GAP
		var middle := side * (HALF_GAP + span*0.5)
		Art.collider(wing, Vector3(middle,0.57,0), Vector3(span,1.14,0.42))
		for h: float in [0.30, 0.86]:
			Art.box(wing, Vector3(middle,h,0), Vector3(span,0.12,0.14), rail)
		for index in 5:
			var x := side*(HALF_GAP+span*index/4.0)
			Art.box(wing, Vector3(x,0.51,0), Vector3(0.17,1.02,0.23), dark)
			Art.box(wing, Vector3(x,0.97,0), Vector3(0.24,0.12,0.29), trim)
			if index < 4:
				_panel_detail(wing, room, x+side*span/8.0)
		var leaf := Node3D.new()
		center_gate.add_child(leaf)
		leaf.position = Vector3(side*HALF_GAP*0.5,0,0.075)
		leaves.append(leaf)
		for h: float in [0.34, 0.92]:
			Art.box(leaf, Vector3(0,h,0), Vector3(HALF_GAP,0.13,0.15), dark)
		for i in 3:
			var x := (i-1)*0.82
			Art.strut(leaf, Vector3(x-0.24,0.36,0),Vector3(x+0.24,0.87,0),0.115,rail)
			Art.box(leaf, Vector3(x,0.88,0.06), Vector3(0.43,0.12,0.085),trim)
		var post := Vector3(side*(HALF_GAP+0.06),0,0.19)
		Art.box(wing,post+Vector3.UP*0.62,Vector3(0.41,1.24,0.45),dark)
		Art.box(wing,post+Vector3.UP*1.19,Vector3(0.47,0.15,0.49),rail)
	# A three-part lock on the approach remains visible as the leaves retract.
	Art.box(self,Vector3(0,0.044,0.65),Vector3(2.15,0.077,0.41),dark)
	for i in 3:
		var x := (i-1)*0.65
		lamps.append(Art.box(self,Vector3(x,0.091,0.65),Vector3(0.51,0.044,0.27),glass_off))
		var mark := Node3D.new()
		mark.position = Vector3(0,0.046,0.13-i*0.62)
		add_child(mark)
		for side: int in [-1,1]:
			Art.strut(mark,Vector3(side*0.36,0,0.17),Vector3(0,0,-0.12),0.065,light)
		mark.hide()
		reflections.append(mark)

func _panel_detail(parent: Node3D, room: int, x: float) -> void:
	match room:
		0:
			for side: int in [-1,1]:
				Art.strut(parent,Vector3(x+side*0.72,0.33,0),Vector3(x-side*0.72,0.83,0),0.068,rail)
		1:
			Art.box(parent,Vector3(x-0.25,0.59,0),Vector3(0.075,0.53,0.10),trim)
			Art.box(parent,Vector3(x+0.17,0.61,0),Vector3(0.87,0.075,0.10),trim)
			Art.box(parent,Vector3(x+0.57,0.73,0),Vector3(0.075,0.27,0.10),trim)
		2:
			Art.box(parent,Vector3(x,0.62,0.04),Vector3(1.82,0.27,0.11),rail)
			for i in 3:
				var stripe := Art.box(parent,Vector3(x+(i-1)*0.54,0.62,0.11),Vector3(0.22,0.29,0.06),trim)
				stripe.rotation.z = -0.26
		3:
			for side: int in [-1,1]:
				Art.strut(parent,Vector3(x+side*0.82,0.80,0),Vector3(x,0.44,0),0.075,trim)
			Art.box(parent,Vector3(x,0.55,0.05),Vector3(0.14,0.39,0.13),rail)
		4:
			Art.box(parent,Vector3(x,0.60,0),Vector3(0.92,0.42,0.14),dark)
			for i in 3:
				var slash := Art.box(parent,Vector3(x+(i-1)*0.27,0.60,0.10),Vector3(0.10,0.34,0.055),trim)
				slash.rotation.z = -0.44
		5:
			Art.box(parent,Vector3(x,0.57,0),Vector3(1.85,0.165,0.18),rail)
			var valve := Art.ring(parent,Vector3(x,0.57,0.15),0.23,0.073,trim)
			valve.rotation.x = PI*0.5
			Art.strut(parent,Vector3(x-0.15,0.43,0.15),Vector3(x+0.15,0.71,0.15),0.05,trim)

func set_remaining(count: int) -> void:
	count = clampi(count,0,3)
	if count == remaining: return
	remaining = count
	for i in lamps.size():
		lamps[i].material_override = light if i < 3-count else glass_off
	center_gate.collision_layer = 0 if count == 0 else 1
	for mark in reflections:
		mark.visible = count == 0

func tick(delta: float) -> void:
	time += delta
	var previous := opened
	opened = move_toward(opened,1.0 if remaining == 0 else 0.0,delta*3.15)
	if opened != previous:
		for i in leaves.size():
			leaves[i].position.x = (2*i-1)*HALF_GAP*(0.5+smoothstep(0.0,1.0,opened))
	if remaining == 0:
		for i in reflections.size():
			var pulse := 0.80+0.20*sin(time*4.2-i*0.8)
			reflections[i].scale = Vector3(pulse,1.0,pulse)
