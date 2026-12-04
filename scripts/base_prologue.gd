extends Node3D

const Art = preload("res://scripts/art.gd")
const FLAGSTONES = preload("res://assets/textures/slate-flagstones.png")
const BASALT = preload("res://assets/textures/basalt-masonry.png")
const LINEN = preload("res://assets/textures/mage-linen.png")
const FLOOR_SHADER = preload("res://shaders/flagstones.gdshader")
const SIGNAL_LOSS = preload("res://shaders/signal_loss.gdshader")

enum Phase { EMPTY, LOCALS, GLITCH, FIGHT, OPEN }
const LODGE_DOOR := -8.0
const SECOND_PAIR_Z := -13.1
const BREACH_Z := -24.3
const GATE_Z := -32.0
const EXIT_Z := -51.2
const FIGHT_CHECKPOINT := Vector3(0,0,-18.7)
const HEARTH := Vector3(-6.2, 0, -6.8)
const HOMES := [Vector3(-3.55,0,-19.85),Vector3(3.2,0,-20.65),
		Vector3(3.15,0,-26.6),Vector3(-2.65,0,-27.3)]
const DEN_MOUTHS := [Vector3(-3.8,0,-17.1),Vector3(3.6,0,-17.45),
		Vector3(4.2,0,-26.3),Vector3(-4.2,0,-26.65)]
const TEAR_Z := [-15.9,-18.8,-21.0,-23.0]
const TEAR_POWER := [0.18,0.29,0.43,0.57]

var phase := Phase.EMPTY
var phase_age := 0.0
var time := 0.0
var tear_index := 0
var residents_seen := 0
var seam_left := 0.0
var seam_span := 0.0
var seam_peak := 0.0
var active := false
var gate := StaticBody3D.new()
var leaves: Array[Node3D] = []
var locks: Array[MeshInstance3D] = []
var gate_lit := 0
var door_open := 0.0
var threshold_glow := Node3D.new()
var faults := CanvasLayer.new()
var frame_filter := ShaderMaterial.new()
var last_tear := 0.0
var flame: Node3D
var hearth_light := OmniLight3D.new()
var mill := Node3D.new()
var splinters: Array[Node3D] = []
var masonry: Material
var limestone := Art.material(Color("#bcb096"))
var timber := Art.material(Color("#71513e"))
var oak := Art.material(Color("#a77c54"))
var copper := Art.material(Color("#c49759"),0.0,0.31)
var unlit := Art.material(Color("#50453e"),0.0,0.28)
var lamp := Art.material(Color("#ffd695"),0.75)
var clear_lamp := Art.material(Color("#99edca"),1.10)
var teal := Art.material(Color("#425f65"))

func _ready() -> void:
	masonry = Art.textured(BASALT, Color("#fff1d8"))
	masonry.set_shader_parameter("repeat_size",Vector3(4.0,1.9,4.0))
	masonry.set_shader_parameter("gain",1.35)
	_build_lodge()
	_build_gate()
	_build_hearth()
	_build_workbench()
	_build_cots()
	_build_garden()
	_build_bridge()
	_build_glitch()

func _node(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

func _wall(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_mask = 0
	add_child(body)
	Art.collider(body,Vector3.UP*size.y*0.5,size)
	Art.box(body,Vector3.UP*size.y*0.5,size,masonry)
	Art.box(body,Vector3.UP*(size.y+0.045),Vector3(size.x+0.07,0.09,size.z+0.07),limestone)

func _solid(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	parent.add_child(body)
	Art.collider(body,at,size)

func _build_lodge() -> void:
	var paving := ShaderMaterial.new()
	paving.shader = FLOOR_SHADER
	paving.set_shader_parameter("slate",FLAGSTONES)
	paving.set_shader_parameter("tint",Color("#f5debf"))
	paving.set_shader_parameter("gain",1.35)
	Art.box(self,Vector3(0,-0.47,0),Vector3(19.3,0.76,17.0),masonry)
	Art.box(self,Vector3(0,-0.05,0),Vector3(18.9,0.10,16.55),paving)
	for side: int in [-1,1]:
		_wall(Vector3(9.1*side,0,0),Vector3(0.65,1.16,16.55))
		_wall(Vector3(5.53*side,0,LODGE_DOOR),Vector3(7.40,1.91,0.67))
		for z: float in [-5.2,0.2,5.65]:
			Art.box(self,Vector3(side*8.99,0.82,z),Vector3(0.68,1.64,0.48),timber)
			Art.box(self,Vector3(side*8.97,1.42,z),Vector3(0.74,0.12,0.54),copper)
	_wall(Vector3(0,0,8.25),Vector3(18.65,0.58,0.56))
	# Patched runner, woven end bands and a little fringe at the doorstep.
	var rug := Art.textured(LINEN,Color("#749890"))
	rug.set_shader_parameter("repeat_size",Vector3(0.85,0.6,0.78))
	rug.set_shader_parameter("texture_mix",0.55)
	rug.set_shader_parameter("gain",1.12)
	Art.box(self,Vector3(0,0.026,0.65),Vector3(3.35,0.034,12.6),rug)
	var weave := Art.material(Color("#ada388"))
	for side in [-1,1]:
		Art.box(self,Vector3(side*1.46,0.048,0.65),Vector3(0.065,0.009,12.52),weave)
		for i in 13:
			var thread := Art.box(self,Vector3(side*1.31,0.049,-4.85+i*0.89),Vector3(0.10,0.010,0.24),weave)
			thread.rotation.y=side*0.51
		for end in [-1,1]:
			for i in 6:
				Art.box(self,Vector3(side*(0.16+i*0.26),0.041,0.65+end*6.40),Vector3(0.06,0.024,0.23),weave)
	for z: float in [-5.1,6.4]:
		Art.box(self,Vector3(0,0.048,z),Vector3(3.08,0.011,0.16),weave)
		for i in 5:
			var stitch := Art.box(self,Vector3((i-2)*0.48,0.058,z-0.28),Vector3(0.23,0.012,0.23),weave)
			stitch.rotation.y=PI/4

func _build_gate() -> void:
	gate.name = "NorthGate"
	gate.position = Vector3(0,0,GATE_Z)
	gate.collision_mask = 0
	add_child(gate)
	Art.collider(gate,Vector3(0,1.05,0),Vector3(3.76,2.10,0.43))
	for side: int in [-1,1]:
		for i in 4:
			Art.box(gate,Vector3(side*2.09,0.32+i*0.58,0),Vector3(0.68,0.55,0.91),limestone)
		var leaf := _node(gate,Vector3(side*0.92,0,0))
		leaves.append(leaf)
		for i in 4:
			Art.box(leaf,Vector3((i-1.5)*0.45,1.05,0),Vector3(0.43,2.03,0.26),oak if i%2==0 else timber)
		for y: float in [0.36,1.65]:
			Art.box(leaf,Vector3(0,y,0.16),Vector3(1.81,0.13,0.09),unlit)
		Art.strut(leaf,Vector3(-0.70,0.44,0.19),Vector3(0.70,1.56,0.19),0.12,copper)
	for i in 9:
		var angle := (i+0.5)*PI/9.0
		var block := Art.box(gate,Vector3(cos(angle)*2.06,2.10+sin(angle)*0.98,0),Vector3(0.76,0.37,0.88),limestone)
		block.rotation.z=atan2(0.98*cos(angle),-2.06*sin(angle))
	for i in 4:
		var jewel := Art.box(gate,Vector3((i-1.5)*0.46,2.10,0.45),Vector3(0.24,0.24,0.08),unlit)
		jewel.rotation.z=PI/4
		locks.append(jewel)
	add_child(threshold_glow)
	for side in [-1,1]:
		var beacon := Vector3(1.61*side,0,GATE_Z-3.05)
		Art.cylinder(threshold_glow,beacon+Vector3.UP*0.14,0.22,0.32,0.55,masonry,8)
		Art.crystal(threshold_glow,beacon+Vector3.UP*0.63,0.175,0.43,clear_lamp,6)
		Art.aura(threshold_glow,beacon+Vector3.UP*0.61,0.96,Color("#7fd5c0"),0.35)
	for i in 4:
		var tip := Vector3(0,0.07,GATE_Z+1.85-i*0.71)
		for side in [-1,1]:
			Art.strut(threshold_glow,tip,tip+Vector3(side*0.41,0,0.30),0.085,clear_lamp)
	threshold_glow.hide()

func _build_hearth() -> void:
	var fireplace := _node(self,HEARTH)
	_solid(fireplace,Vector3(0,0.76,0.22),Vector3(2.88,1.52,1.12))
	Art.box(fireplace,Vector3(0,0.11,0.48),Vector3(3.2,0.22,2.10),masonry)
	Art.box(fireplace,Vector3(0,0.97,-0.30),Vector3(2.65,1.72,0.38),unlit)
	for side in [-1,1]:
		Art.box(fireplace,Vector3(side*1.24,0.94,0.12),Vector3(0.53,1.69,0.95),masonry)
	Art.box(fireplace,Vector3(0,1.86,0.07),Vector3(3.25,0.29,1.17),limestone)
	Art.box(fireplace,Vector3(0,2.17,-0.09),Vector3(2.25,0.49,0.82),masonry)
	Art.box(fireplace,Vector3(0,2.61,-0.19),Vector3(1.24,0.43,0.66),masonry)
	flame=_node(fireplace,Vector3(0,0.37,0.22))
	var ember := Art.material(Color("#eb853b"),1.45)
	for i in 5:
		var x := (i-2)*0.28
		Art.crystal(flame,Vector3(x,0.36,0.11*sin(i*1.9)),0.23,0.95-absf(x)*0.6,ember if i%2==0 else lamp)
	for side in [-1,1]:
		Art.strut(fireplace,Vector3(-0.80,0.26,0.13+side*0.18),Vector3(0.73,0.28,0.25-side*0.18),0.20,timber)
	hearth_light.position=Vector3(0,1.30,1.05)
	hearth_light.light_color=Color("#ffac6b")
	hearth_light.omni_range=7.0
	fireplace.add_child(hearth_light)

func _build_workbench() -> void:
	var bench := _node(self,Vector3(6.05,0,-6.35))
	_solid(bench,Vector3(0,0.46,0),Vector3(3.70,0.92,1.17))
	Art.box(bench,Vector3(0,0.89,0),Vector3(3.77,0.18,1.24),oak)
	for x: float in [-1.54,1.54]:
		for z: float in [-0.42,0.42]:
			Art.box(bench,Vector3(x,0.43,z),Vector3(0.16,0.86,0.19),timber)
	var vials := [Art.material(Color("#71b6b0"),0.15),Art.material(Color("#a97d9a")),lamp]
	for i in 5:
		var at:=Vector3(-1.14+i*0.50,0.99,-0.15+0.19*sin(i*2.0))
		var h:=0.28+0.09*(i%3)
		Art.cylinder(bench,at+Vector3.UP*h*0.5,0.15,0.16,h,vials[i%3],8)
		Art.cylinder(bench,at+Vector3.UP*(h+0.06),0.062,0.072,0.12,copper,8)
	for i in 2:
		Art.box(bench,Vector3(0,1.84+i*0.6,-0.82),Vector3(3.85,0.13,0.57),oak)
		for book in 6:
			var height := 0.25 + 0.06 * ((book+i)%3)
			var volume := Art.box(bench,Vector3(-1.45+book*0.43,1.91+i*0.6+height*0.5,-0.82),Vector3(0.21,height,0.32),vials[(book+i)%3])
			volume.rotation.z=0.07*(book%2)

func _build_cots() -> void:
	var linen:=Art.material(Color("#c6b997"))
	for side: int in [-1,1]:
		var bed := _node(self,Vector3(side*7.65,0,4.00))
		_solid(bed,Vector3.UP*0.31,Vector3(1.62,0.62,3.02))
		Art.box(bed,Vector3.UP*0.28,Vector3(1.66,0.47,3.18),timber)
		Art.box(bed,Vector3.UP*0.56,Vector3(1.57,0.17,3.06),linen)
		Art.box(bed,Vector3(0,0.675,0.35),Vector3(1.60,0.09,1.96),teal)
		Art.box(bed,Vector3(0,0.72,-1.07),Vector3(1.17,0.20,0.54),linen)
		Art.box(bed,Vector3(0,0.74,-1.55),Vector3(1.69,0.39,0.14),oak)
		var stand := Vector3(side*7.58,0,1.62)
		Art.cylinder(self,stand+Vector3.UP*0.35,0.36,0.41,0.70,timber,8)
		Art.cylinder(self,stand+Vector3.UP*0.82,0.13,0.17,0.24,lamp,8)
		Art.light(self,stand+Vector3.UP*1.16,Color("#ffd99a"),0.63,3.4)

func _build_garden() -> void:
	# Garden beds and the water wheel are set back from the path the animals use.
	var water:=Art.material(Color("#466e74"),0.10,0.35)
	var clay:=Art.material(Color("#a1674c"))
	var foliage:=Art.material(Color("#73916a"))
	var petals:=Art.material(Color("#dfba78"))
	var paving:=Art.textured(BASALT,Color("#b4ac92"))
	paving.set_shader_parameter("repeat_size",Vector3(3.2,1.3,3.2))
	paving.set_shader_parameter("texture_mix",0.40)
	Art.box(self,Vector3(0,-0.19,-11.25),Vector3(4.4,0.38,7.4),oak)
	for side in [-1,1]:
		_wall(Vector3(side*2.18,0,-11.25),Vector3(0.26,0.68,6.5))
		for z: float in [-8.5,-11.15,-13.8]:
			Art.box(self,Vector3(side*2.09,1.03,z),Vector3(0.26,2.06,0.27),timber)
			Art.box(self,Vector3(side*2.09,1.83,z),Vector3(0.41,0.16,0.40),copper)
		Art.box(self,Vector3(side*2.07,2.09,-11.18),Vector3(0.19,0.18,6.36),timber)
		_wall(Vector3(side*4.60,0,-14.37),Vector3(5.18,0.74,0.44))
		_wall(Vector3(side*7.04,0,-23.25),Vector3(0.46,0.93,18.22))
		_wall(Vector3(side*4.47,0,GATE_Z),Vector3(5.20,1.38,0.56))
	for i in 13:
		Art.box(self,Vector3(0,0.012,-8.28-i*0.47),Vector3(4.05,0.019,0.043),timber)
	var patio:=Art.textured(BASALT,Color("#c6be9e"))
	patio.set_shader_parameter("repeat_size",Vector3(5.5,2.0,5.5))
	patio.set_shader_parameter("texture_mix",0.46)
	Art.box(self,Vector3(0,-0.23,-23.2),Vector3(14.2,0.46,18.1),patio)
	for side in [-1,1]:
		for z: float in [-18.1,-25.9]:
			var bed:=_node(self,Vector3(side*5.73,0,z))
			Art.box(bed,Vector3.UP*0.16,Vector3(1.52,0.32,5.4),clay)
			_solid(bed,Vector3.UP*0.18,Vector3(1.40,0.36,5.15))
			Art.box(bed,Vector3.UP*0.32,Vector3(1.19,0.12,5.02),timber)
			for i in 4:
				var at:=Vector3(0,0.34,-1.87+i*1.24)
				Art.strut(bed,at,at+Vector3(0,0.66,0),0.049,foliage)
				for j in 3:
					var leaf:=Art.orb(bed,at+Vector3((j-1)*0.23,0.27+0.08*(j%2),0),0.24,foliage,6)
					leaf.scale=Vector3(1.10,0.45,0.70)
					leaf.rotation.z=(j-1)*0.62
				Art.orb(bed,at+Vector3(0,0.69,0),0.14,petals,6)
			var spout:=_node(bed,Vector3(-side*0.69,0.53,-1.90))
			Art.box(spout,Vector3.ZERO,Vector3(0.65,0.08,0.12),copper)
			Art.box(spout,Vector3(-side*0.24,-0.17,0),Vector3(0.065,0.34,0.08),water)
		for n in 5:
			var root_at:=Vector3(side*6.88,1.26,-15.6-3.5*n)
			Art.box(self,root_at,Vector3(0.20,1.03,0.22),timber)
			Art.strut(self,root_at+Vector3.UP*0.41,root_at+Vector3(0,-0.15,-3.06),0.065,oak)
	for i in 11:
		var at:=Vector3(sin(i*0.52)*0.92,0.017,-14.65-i*1.53)
		var slab:=Art.box(self,at,Vector3(2.62,0.028,1.23),paving)
		slab.rotation.y=sin(i*2.1)*0.09
	# The path crossings give the screen tears a visible source in the ground.
	for i in TEAR_Z.size():
		var seam:=_node(self,Vector3(0,0.069,TEAR_Z[i]))
		for j in 5:
			var a:=Vector3(-2.7+j*1.08,0,0.21*sin(j*2.0))
			var b:=Vector3(-2.7+(j+1)*1.08,0,0.21*sin((j+1)*2.0))
			Art.strut(seam,a,b,0.035+0.012*i,teal if i<2 else copper)
	mill.position=Vector3(6.75,1.25,-22.17)
	add_child(mill)
	for side in [-1,1]:
		var rim:=Art.ring(mill,Vector3.RIGHT*side*0.27,1.09,0.15,oak)
		rim.rotation.z=PI/2
	for i in 8:
		var spoke:=Vector3(0,cos(i*TAU/8),sin(i*TAU/8))
		Art.strut(mill,Vector3.ZERO,spoke,0.085,copper)
		var paddle:=Art.box(mill,spoke*1.11,Vector3(0.79,0.28,0.11),timber)
		paddle.rotation.x=i*TAU/8

func _parapet(a: Vector2,b: Vector2) -> void:
	var length:=a.distance_to(b)
	var middle:=(a+b)*0.5
	var along_x:=absf(b.x-a.x)>absf(b.y-a.y)
	var size:=Vector3(length+0.12,0.54,0.24) if along_x else Vector3(0.24,0.54,length+0.12)
	_wall(Vector3(middle.x,0,middle.y),size)
	var spans:=ceili(length/2.6)
	for i in spans+1:
		var at:=a.lerp(b,i/float(spans))
		Art.box(self,Vector3(at.x,0.50,at.y),Vector3(0.32,1.0,0.32),masonry)
	Art.strut(self,Vector3(a.x,0.96,a.y),Vector3(b.x,0.96,b.y),0.10,copper)

func _build_bridge() -> void:
	# The stone walk crosses the millrace, turns along the gallery, then enters the bunker.
	var river:=Art.material(Color("#365966"),0.10,0.36)
	Art.box(self,Vector3(2,-1.32,-37.6),Vector3(52,0.13,10.0),river)
	for i in 24:
		var ripple:=Vector3(-23+(i*7)%48,-1.245,-33.8-fposmod(i*2.43,8.0))
		Art.box(self,ripple,Vector3(0.94+0.15*(i%4),0.016,0.055),teal)
	for side in [-1,1]:
		for i in 4:
			var piling:=Vector3(side*(3.1+i*3.2),-0.81,-41.88+0.37*sin(i*3.3))
			Art.cylinder(self,piling,0.17,0.20,0.99,timber,8)
			Art.cylinder(self,piling+Vector3.UP*0.31,0.19,0.19,0.09,copper,8)
	Art.box(self,Vector3(0,-0.24,-35.20),Vector3(4.44,0.48,6.54),masonry)
	Art.box(self,Vector3(4.96,-0.245,-38.0),Vector3(14.50,0.49,4.36),masonry)
	Art.box(self,Vector3(10.0,-0.24,-46.75),Vector3(4.44,0.48,13.42),masonry)
	for section in [[Vector2(-2.1,-32),Vector2(-2.1,-40.1)],
			[Vector2(2.1,-32),Vector2(2.1,-35.9)], [Vector2(2.1,-35.9),Vector2(12.1,-35.9)],
			[Vector2(-2.1,-40.1),Vector2(7.9,-40.1)], [Vector2(7.9,-40.1),Vector2(7.9,-52.7)],
			[Vector2(12.1,-35.9),Vector2(12.1,-52.7)]]:
		_parapet(section[0],section[1])
	var bastion:=Art.forged(Color("#829799"))
	var black:=Art.material(Color("#283840"))
	# A receiving platform and the lit embrasures identify the destination from the turn.
	Art.box(self,Vector3(10,-0.45,-55.15),Vector3(12.4,0.90,5.10),masonry)
	Art.box(self,Vector3(10,0.11,-54.1),Vector3(4.20,0.22,2.5),bastion)
	Art.box(self,Vector3(10,1.49,-57.15),Vector3(5.65,2.98,0.70),black)
	for side in [-1,1]:
		var tower:=_node(self,Vector3(10+side*4.08,0,-54.9))
		Art.box(tower,Vector3.UP*1.33,Vector3(3.3,2.66,3.02),bastion)
		Art.box(tower,Vector3.UP*2.62,Vector3(3.57,0.29,3.22),black)
		Art.box(tower,Vector3(0,1.66,1.52),Vector3(2.71,0.46,0.16),black)
		for i in 4:
			Art.box(tower,Vector3((i-1.5)*0.59,1.65,1.61),Vector3(0.31,0.10,0.07),clear_lamp)
		Art.box(tower,Vector3(side*0.61,3.00,-0.27),Vector3(1.24,0.71,1.65),bastion)
	for side in [-1,1]:
		var post:=_node(self,Vector3(10+side*1.85,0,-51.75))
		Art.box(post,Vector3.UP*1.42,Vector3(0.69,2.84,0.88),bastion)
		for i in 4:
			Art.box(post,Vector3(0,0.42+i*0.54,0.46),Vector3(0.52,0.15,0.06),copper if i%2==0 else black)
		Art.box(post,Vector3(0,2.78,0.41),Vector3(0.40,0.13,0.12),clear_lamp)
	Art.box(self,Vector3(10,3.03,-51.75),Vector3(4.38,0.39,1.02),bastion)
	_wall(Vector3(10,0,-53.13),Vector3(4.40,0.87,0.30))
	for trail in [[Vector2(0,-33),Vector2(0,-38)], [Vector2(0,-38),Vector2(10,-38)], [Vector2(10,-38),Vector2(10,-51)]]:
		var a:Vector2=trail[0]
		var b:Vector2=trail[1]
		var direction:=a.direction_to(b)
		var transverse:=Vector2(-direction.y,direction.x)
		var count:=ceili(a.distance_to(b)/1.8)
		for j in count:
			var p:=a.lerp(b,(j+0.5)/count)
			for side in [-1,1]:
				var tip:=p+direction*0.18
				var tail:Vector2=p-direction*0.16+transverse*side*0.28
				Art.strut(threshold_glow,Vector3(tail.x,0.045,tail.y),Vector3(tip.x,0.045,tip.y),0.065,clear_lamp)

func _build_glitch() -> void:
	# Under the HUD, so the seams belong to the game Ilya is inside.
	faults.layer=0
	add_child(faults)
	var image := ColorRect.new()
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	faults.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame_filter.shader=SIGNAL_LOSS
	image.material=frame_filter
	faults.hide()
	var split_inks := [Art.material(Color("#f57994"),0.86),Art.material(Color("#76e5ea"),0.76),lamp]
	for i in 4:
		var rip := _node(self,Vector3.ZERO)
		for band in 7:
			var offset := sin(band*4.1+i)*0.42
			Art.box(rip,Vector3(offset,0.24+band*0.25,0.05*(band%2)),Vector3(0.42+absf(offset)*2.1,0.12,0.10),split_inks[(i+band)%3])
		rip.hide()
		splinters.append(rip)

func start(_game: Node3D) -> void:
	active=true
	phase=Phase.EMPTY
	phase_age=0
	time=0
	tear_index=0
	residents_seen=0
	seam_left=0.0
	door_open=0
	gate_lit=0
	gate.collision_layer=1
	for i in leaves.size():
		leaves[i].position.x=(2*i-1)*0.92
	for lock in locks: lock.material_override=unlit
	threshold_glow.hide()
	for rip in splinters: rip.hide()
	_set_tear(0.0)

func _meet(game: Node3D, total:int, at_home:=false) -> void:
	while residents_seen<total:
		var i:=residents_seen
		var resident: Node3D = game.spawn_base_creature(i%2,to_global(HOMES[i]))
		if not at_home:
			resident.global_position=to_global(DEN_MOUTHS[i])
		residents_seen+=1

func camera_target(world_player: Vector3) -> Vector3:
	var p:=to_local(world_player)
	# The further bank and the residents stay in frame when the player takes a side path.
	if p.z>LODGE_DOOR:
		return to_global(Vector3(p.x*0.32,0,p.z-1.55))
	if p.z>GATE_Z:
		return to_global(Vector3(p.x*0.40,0,p.z-1.20))
	return to_global(Vector3(p.x,0,p.z-1.35))

func area_name(world_player: Vector3) -> String:
	var z:=to_local(world_player).z
	if z>=LODGE_DOOR: return "Сторожка у переправы"
	if z>GATE_Z: return "Мельничный сад"
	return "Галерея Бастиона"

func _set_tear(power: float) -> void:
	faults.visible = power>0.001
	if faults.visible:
		frame_filter.set_shader_parameter("strength",power)
		frame_filter.set_shader_parameter("frame_step",floorf(time*14.0))
	last_tear=power

func _breach(game: Node3D, immediate:=false) -> void:
	phase=Phase.FIGHT
	phase_age=0.0
	game.checkpoint=to_global(FIGHT_CHECKPOINT)
	for i in game.base_creatures.size():
		var resident:Node3D=game.base_creatures[i]
		var rip:=splinters[i]
		rip.global_position=resident.global_position
		rip.scale=Vector3.ONE
		rip.show()
		resident.corrupt(immediate)
	_set_tear(0.68)
	game.audio.play("rewrite")

func restart_combat(game: Node3D) -> void:
	start(game)
	_meet(game,4,true)
	_breach(game,true)

func tick(delta: float,game: Node3D) -> void:
	if not active: return
	time+=delta
	phase_age+=delta
	mill.rotation.x=fmod(mill.rotation.x+delta*0.31,TAU)
	flame.scale.y=1.0+0.055*sin(time*8.0)+0.043*sin(time*4.1)
	hearth_light.light_energy=1.12+0.05*sin(time*5.7)
	var player:=to_local(game.mage.global_position)
	match phase:
		Phase.EMPTY:
			if player.z<=LODGE_DOOR+1.25:
				_meet(game,2)
				phase=Phase.LOCALS
				phase_age=0.0
		Phase.LOCALS:
			if player.z<=SECOND_PAIR_Z:
				_meet(game,4)
				phase=Phase.GLITCH
				phase_age=0.0
		Phase.GLITCH:
			if player.z<=BREACH_Z:
				_breach(game)
				return
			if tear_index<TEAR_Z.size() and player.z<=TEAR_Z[tear_index]:
				seam_peak=TEAR_POWER[tear_index]
				seam_span=0.15+tear_index*0.045
				seam_left=seam_span
				tear_index+=1
				game.audio.play("signal")
			_set_tear(seam_peak*smoothstep(0.0,maxf(0.01,seam_span),seam_left))
			seam_left=maxf(0.0,seam_left-delta)
		Phase.FIGHT:
			if phase_age<0.48:
				_set_tear(maxf(0,0.68-phase_age*3.5))
				for i in splinters.size():
					var rip:=splinters[i]
					rip.scale=Vector3(1.0+phase_age, maxf(0.02,1.0-phase_age*2.1),1.0)
			elif splinters[0].visible:
				for rip in splinters: rip.hide()
				_set_tear(0.0)
			var count:=0
			for creature in game.base_creatures:
				if is_instance_valid(creature) and creature.kind>=2 and creature.health>0:
					count+=1
			while gate_lit < 4-count:
				locks[gate_lit].material_override=clear_lamp
				gate_lit+=1
			if count==0 and game.mage.health>0:
				phase=Phase.OPEN
				phase_age=0.0
				gate.collision_layer=0
				threshold_glow.show()
				for rip in splinters: rip.hide()
				_set_tear(0.0)
				game.audio.play("clear")
		Phase.OPEN:
			door_open=minf(1.0,door_open+delta*1.7)
			for i in leaves.size():
				leaves[i].position.x=(2*i-1)*(0.92+smoothstep(0.0,1.0,door_open)*1.87)
			if absf(player.x-10.0)<1.86 and player.z<EXIT_Z:
				active=false
				game.finish_base()
