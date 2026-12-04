extends RefCounted

const Art = preload("res://scripts/art.gd")
const INK := Color("#303346")
const CREAM := Color("#f4dfbd")

static func sign_at(parent: Node3D, text: String, y: float, color: Color) -> Label3D:
	var sign := Label3D.new()
	sign.text = text
	sign.position.y = y
	sign.font_size = 48
	sign.pixel_size = 0.0072
	sign.modulate = color
	sign.outline_size = 7
	sign.outline_modulate = INK
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(sign)
	return sign

static func relay(mark: Node3D, tone: Material) -> void:
	var shell := Art.material(INK,0,0.22)
	var metal := Art.material(Color("#9e8e85"),0,0.29)
	Art.box(mark,Vector3.UP*0.15,Vector3(1.02,0.30,0.75),shell)
	Art.box(mark,Vector3.UP*0.63,Vector3(0.58,0.79,0.48),metal)
	for y in [0.48,0.68,0.88]:
		Art.box(mark,Vector3(0,y,0.04),Vector3(0.72,0.07,0.57),tone)
	for x in [-0.22,0.22]:
		Art.cylinder(mark,Vector3(x,1.13,0),0.065,0.085,0.26,metal,8)
	var caption := sign_at(mark,"РЕЛЕ",1.58,CREAM)
	caption.name = "Callsign"
	var lamp := Art.orb(mark,Vector3.UP*1.17,0.13,tone,8)
	lamp.name = "Pilot"

static func pellet(mark: Node3D, big: bool, tone: Material) -> void:
	var size := 0.36 if big else 0.16
	Art.orb(mark,Vector3.UP*(0.13+size*0.5),size,tone,10)
	if big:
		Art.ring(mark,Vector3.UP*0.047,0.54,0.085,tone)

static func gate(mark: Node3D, number: int, tone: Material) -> void:
	var dark := Art.material(INK)
	var white := Art.material(CREAM,0.22)
	for x in [-1.29,1.29]:
		Art.box(mark,Vector3(x,0.12,0),Vector3(0.38,0.24,0.44),dark)
		Art.box(mark,Vector3(x,1.22,0),Vector3(0.13,2.20,0.16),tone)
	Art.box(mark,Vector3(0,2.33,0),Vector3(2.72,0.22,0.16),dark)
	for column in 10:
		for row in 2:
			if (column+row)%2 == 0:
				Art.box(mark,Vector3(-1.215+column*0.27,2.275+row*0.11,0.09),Vector3(0.267,0.11,0.018),white)
	for j in 6:
		Art.box(mark,Vector3(-1.075+j*0.43,0.045,0),Vector3(0.28,0.014,0.13),white)
	var caption := sign_at(mark, "СЕКТОР 1" if number == 0 else "ФИНИШ · РЫВОК",2.73,CREAM)
	caption.name = "Callsign"
	var lamp := Art.orb(mark,Vector3(1.24,2.52,0),0.14,tone,8)
	lamp.name = "Pilot"

static func dojo(mark: Node3D, tone: Material) -> void:
	Art.ring(mark,Vector3.UP*0.048,1.82,0.10,tone)
	for i in 4:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,i*PI*0.5)
		Art.strut(mark,ray*1.64+Vector3.UP*0.055,ray*1.98+Vector3.UP*0.055,0.10,tone)

static func beacon(mark: Node3D) -> void:
	var shell := Art.material(INK,0,0.35)
	Art.cylinder(mark,Vector3.UP*0.16,0.28,0.43,0.32,shell,8)
	Art.cylinder(mark,Vector3.UP*0.46,0.19,0.24,0.35,shell,8)
	var lens := Art.cylinder(mark,Vector3.UP*0.78,0.22,0.24,0.34,Art.material(Color("#51647b"),0.11),8)
	lens.name = "Lens"
	var lamp := Art.ring(mark,Vector3.UP*0.045,0.51,0.075,Art.material(Color("#7694bc"),0.42))
	lamp.name = "BaseRing"
	var caption := sign_at(mark,"ОГОНЬ",1.30,CREAM)
	caption.name = "Callsign"

static func runway(mark: Node3D, tone: Material) -> void:
	var chalk := Art.material(Color("#e0deca"),0.28)
	for side in [-1,1]:
		Art.box(mark,Vector3(side*0.90,0.04,0),Vector3(0.095,0.025,3.05),tone)
		for n in 3:
			Art.box(mark,Vector3(side*(0.58-n*0.17),0.045,1.20),Vector3(0.085,0.025,0.37),chalk)
	for z in [-0.90,-0.30,0.30]:
		Art.box(mark,Vector3(0,0.045,z),Vector3(0.08,0.025,0.30),chalk)
	var sign_node := sign_at(mark,"ПОЛОСА",0.72,CREAM)
	sign_node.name = "Callsign"

static func block(mark: Node3D, tone: Material) -> void:
	var shadow := Art.material(Color("#663e46"))
	var shine := Art.material(Color("#ffd68a"),0.52)
	Art.ring(mark,Vector3.UP*0.048,0.74,0.07,shine)
	Art.box(mark,Vector3.UP*1.27,Vector3(0.91,0.82,0.80),shadow)
	var face := Art.box(mark,Vector3(0,1.29,0.035),Vector3(0.80,0.71,0.81),tone)
	face.name = "Face"
	for x in [-0.30,0.30]:
		for y in [1.02,1.55]:
			Art.box(mark,Vector3(x,y,0.45),Vector3(0.056,0.056,0.022),shadow)
	var stamp := sign_at(mark,"!",1.35,CREAM)
	stamp.position.z = 0.48

static func coin(mark: Node3D) -> void:
	var brass := Art.material(Color("#cf8b3e"),0.54)
	var gold := Art.material(Color("#ffe199"),0.74)
	var disc := Art.cylinder(mark,Vector3.UP*0.79,0.35,0.35,0.13,brass,16)
	disc.rotation.x = PI*0.35
	for side in [-1,1]:
		Art.ring(disc,Vector3.UP*side*0.071,0.255,0.045,gold)
		Art.box(disc,Vector3.UP*side*0.078,Vector3(0.08,0.025,0.25),gold)

static func pipe(mark: Node3D) -> void:
	var iron := Art.material(Color("#43836e"),0.12,0.20)
	var rim := Art.material(Color("#8ec49b"),0.25,0.22)
	Art.cylinder(mark,Vector3.UP*0.31,0.53,0.55,0.62,iron,12)
	Art.cylinder(mark,Vector3.UP*0.69,0.69,0.69,0.24,rim,12)
	Art.cylinder(mark,Vector3.UP*0.82,0.51,0.51,0.014,Art.material(INK),12)

static func landing_spot(mark: Node3D, caption: String, y: float, radius: float) -> void:
	var ink := Art.material(Color("#d1ac7d"),0.20)
	for i in 8:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)
		var edge := dir.rotated(Vector3.UP,PI/2)
		var at := dir*radius + Vector3.UP*0.071
		Art.strut(mark,at-edge*0.20,at+edge*0.20,0.063,ink)
	var label := sign_at(mark,caption,y,CREAM)
	label.name = "Callsign"
