extends Node3D

const Art = preload("res://scripts/art.gd")
const GRID := 320
const SPAN := 20.0
const GLYPHS := {
	"1": ["010","110","010","010","111"], "8": ["111","101","111","101","111"],
	"3": ["111","001","111","001","111"], "6": ["111","100","111","101","111"],
}

var theme := -1
var ink: Image
var layout: Node3D
var batches := {}
var palette := {}
var signal_groups: Array[Node3D] = []
var radar: Node3D
var windsock: Node3D
var flywheel: Node3D
var water_bands: Array[Node3D] = []

func setup(slot: int) -> void:
	if is_instance_valid(layout):
		remove_child(layout)
		layout.queue_free()
	signal_groups.clear()
	water_bands.clear()
	radar = null
	windsock = null
	flywheel = null
	theme = slot
	layout = Node3D.new()
	layout.name = "Airfield" if slot == 4 else "Waterworks"
	add_child(layout)
	if slot != 4 and slot != 5:
		return
	ink = Image.create_empty(GRID,GRID,false,Image.FORMAT_RGB8)
	if slot == 4:
		_paint_airfield()
		_airfield()
	else:
		_paint_waterworks()
		_waterworks()
	_floor_mesh()
	_back_wall(slot)
	_bake_boxes()
	ink = null
	sample(0.0)

func sample(time: float) -> void:
	if theme == 4 and is_instance_valid(radar):
		radar.rotation.y = time * 0.96
		windsock.rotation.y = 0.40 + sin(time * 1.65) * 0.11
		windsock.rotation.z = -0.20 + sin(time * 3.25) * 0.085
		var step := posmod(floori(time * 4.0), 6)
		for i in signal_groups.size():
			signal_groups[i].visible = posmod(step - i,6) <= 1
	elif theme == 5 and is_instance_valid(flywheel):
		flywheel.rotation.z = -time * 0.72
		for i in water_bands.size():
			water_bands[i].position.z = -8.65 + i * 1.49 + fposmod(time * 0.64,1.49)

func _rect(x: int, y: int, w: int, h: int, shade: String) -> void:
	var region := Rect2i(x,y,w,h).intersection(Rect2i(Vector2i.ZERO,ink.get_size()))
	if region.has_area():
		ink.fill_rect(region,Color(shade))

func _glyph(value: String, x: int, y: int, sx: int, sy: int, shade: String, inverted := false) -> void:
	for letter in value.length():
		var glyph: Array = GLYPHS[value[letter]]
		for col in 3:
			for row in 5:
				if glyph[row][col] == "1":
					var u := letter*4+col
					var v := row
					if inverted:
						u = value.length()*4-2-u
						v = 4-row
					_rect(x+u*sx,y+v*sy,sx,sy,shade)

func _paint_airfield() -> void:
	ink.fill(Color("#646f71"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 81281
	# Large cast-concrete slabs on the apron, with expansion joints and patched corners.
	for y in range(0,GRID,40):
		for x in range(-22,GRID,46):
			var left := x + (20 if y%80 == 0 else 0)
			var shades := ["#667372","#6a7775","#707a75","#657271"]
			_rect(left,y,45,39,shades[rng.randi_range(0,3)])
			_rect(left,y,44,1,"#7d8580")
			_rect(left,y+1,1,37,"#75807c")
			_rect(left+44,y,1,39,"#515e61")
			_rect(left+2,y+38,42,1,"#546263")
	# Grass gutter, tarmac and dark bitumen seam align with the trial's center at x=-3.85.
	_rect(23,0,12,GRID,"#66745f")
	_rect(34,0,3,GRID,"#a5a48b")
	_rect(37,0,117,GRID,"#525f63")
	_rect(44,0,100,GRID,"#39474d")
	_rect(49,0,87,GRID,"#425055")
	_rect(46,0,2,GRID,"#959e94")
	_rect(141,0,2,GRID,"#959e94")
	for y in range(0,GRID,33):
		_rect(48,y,93,1,"#364349")
	for i in 660:
		var x := rng.randi_range(3,316)
		var y := rng.randi_range(1,317)
		if x >= 49 and x <= 138:
			_rect(x,y,rng.randi_range(1,3),1,"#47555a" if i%3 else "#39474d")
		elif x>154:
			_rect(x,y,rng.randi_range(1,4),1,"#71807c" if i%2 else "#606e6e")
	for x in [53,58,63,68,114,119,124,129]:
		for y in [14,291]:
			_rect(x,y,2,15,"#bac1ae")
	for y in range(45,280,24):
		if y<126 or y>188:
			_rect(97,y,2,12,"#a5afa5")
	_glyph("18",82,34,4,4,"#afb8ad")
	_glyph("36",82,266,4,4,"#afb8ad",true)
	for i in 14:
		var x := rng.randi_range(72,123)
		var y := rng.randi_range(60,225)
		_rect(x,y,1,rng.randi_range(7,22),"#37464a")
	# The yellow taxi line rounds off onto the apron in small pixel steps.
	_rect(158,141,56,2,"#c5a967")
	for i in 9:
		var a := (i+0.5)*PI/18.0
		_rect(211+roundi(sin(a)*29.0),140+roundi((1-cos(a))*29.0),5,3,"#c5a967")
	_rect(241,169,2,87,"#c5a967")
	for x in [194,270]:
		_rect(x,46,2,32,"#bdad82")
		_rect(x,76,17,2,"#bdad82")
	for y in range(8,GRID-8,12):
		_rect(9,y,7,3,"#81917c")
		_rect(304,y,6,3,"#899082")

func _paint_waterworks() -> void:
	ink.fill(Color("#926e56"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 30019
	# A herringbone of large worn clay pavers: every tile has a chipped lower edge.
	for row in range(-1,31):
		var y := row*11
		for col in range(-1,15):
			var x := col*24+posmod(row,2)*12
			var tones := ["#956e55","#9f7558","#96715b","#a17b5f","#98745d"]
			_rect(x,y,23,10,tones[rng.randi_range(0,4)])
			_rect(x+1,y,21,1,"#b58e6b")
			_rect(x,y+1,1,7,"#a88865")
			_rect(x+2,y+9,21,1,"#705748")
			_rect(x+23,y,1,11,"#775e50")
			if rng.randf()<0.32:
				_rect(x+rng.randi_range(2,10),y+rng.randi_range(2,6),rng.randi_range(2,7),1,"#aa8062")
	# Glazed access tiles on the right lead from the sprung block to the one green pipe.
	for row in range(2,25):
		var y := row*12
		for col in range(4):
			var x := 197+col*15
			var apron := "#ae9171" if (row+col)%2 else "#b19678"
			_rect(x,y,14,11,apron)
			_rect(x+1,y,12,1,"#cab092")
			_rect(x+1,y+10,13,1,"#91765e")
	for x in [193,258]:
		_rect(x,24,2,274,"#745e52")
		for y in range(26,296,12):
			_rect(x,y,2,8,"#b39b70")
	# The recessed channel is painted flush with the floor. Its two bridges remain traversable.
	_rect(25,0,53,GRID,"#6d655b")
	_rect(29,0,44,GRID,"#43665f")
	_rect(33,0,37,GRID,"#386673")
	for i in 130:
		var w := rng.randi_range(2,11)
		_rect(rng.randi_range(34,69-w),rng.randi_range(0,318),w,1,"#52858b" if i%3 else "#2e5667")
	for x in [22,72]:
		for y in range(-4,GRID,17):
			_rect(x,y,7,16,"#a99b7b")
			_rect(x,y,7,2,"#c5b68b")
			_rect(x+1,y+14,6,2,"#7c7869")
	for y in [79,239]:
		_rect(17,y-2,66,27,"#665951")
		for j in 6:
			_rect(17+j*11,y,10,22,"#b19069")
			_rect(18+j*11,y+1,8,2,"#c8a980")
			_rect(18+j*11,y+20,8,2,"#8b7059")
	for y in [43,154,286]:
		_rect(125,y,26,12,"#796956")
		_rect(126,y+1,24,10,"#534f4b")
		for x in range(128,150,4):
			_rect(x,y+2,2,8,"#958b73")

func _floor_mesh() -> void:
	var mesh_data := []
	mesh_data.resize(Mesh.ARRAY_MAX)
	var edge := SPAN*0.5
	mesh_data[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-edge,0,-edge),Vector3(edge,0,-edge),Vector3(edge,0,edge),Vector3(-edge,0,edge)])
	mesh_data[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
	mesh_data[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	mesh_data[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2,0,2,3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh_data)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = ImageTexture.create_from_image(ink)
	paint.albedo_color = Color("#c4c2bc")
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.96
	var floor_model := Art.mesh(layout,mesh,Vector3.UP*0.022,paint)
	floor_model.name = "PaintedFloor"
	floor_model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _back_wall(slot: int) -> void:
	# Both murals have a gap exactly as wide as the gate. The entrance stays in view.
	ink = Image.create_empty(GRID,64,false,Image.FORMAT_RGB8)
	var sky := ["#7998a4","#92a9af","#acb8af","#c1bcac","#d9c6a6"] if slot==4 else ["#769d9e","#8cb1a9","#a7bcb0","#b9c7ab","#d1c9aa"]
	for i in sky.size():
		_rect(0,i*10,GRID,15,sky[i])
	for cloud in [Vector3i(4,14,34),Vector3i(55,18,22),Vector3i(91,9,31),Vector3i(208,13,42),Vector3i(268,6,26)]:
		_rect(cloud.x,cloud.y+2,cloud.z,2,"#d7d5c1")
		_rect(cloud.x+4,cloud.y,cloud.z-10,3,"#e5deca")
		_rect(cloud.x+9,cloud.y-2,cloud.z-18,3,"#e5deca")
	for x in range(0,GRID,2):
		var far_y := 37+roundi(3.0*sin(x*0.061)+4.0*sin(x*0.029))
		var near_y := 45+roundi(2.0*sin(x*0.088)+4.0*sin(x*0.063))
		_rect(x,far_y,2,64-far_y,"#87948b" if slot==4 else "#829c83")
		_rect(x,near_y,2,64-near_y,"#687f78" if slot==4 else "#637f71")
	if slot==4:
		# Distant terminal windows and a control tower break the low ridge.
		for terminal in [Vector3i(14,41,31),Vector3i(67,37,18),Vector3i(236,42,29),Vector3i(286,39,27)]:
			_rect(terminal.x,terminal.y,terminal.z,9,"#617579")
			_rect(terminal.x-1,terminal.y-1,terminal.z+2,2,"#a6aea1")
			for x in range(terminal.x+2,terminal.x+terminal.z-2,4):
				_rect(x,terminal.y+2,2,2,"#d2baa0")
		_rect(257,23,4,24,"#63797a")
		_rect(254,20,10,5,"#75898a")
		_rect(253,18,12,2,"#5c7379")
		_rect(259,13,1,6,"#62777b")
		_rect(0,51,GRID,13,"#83927e")
		_rect(0,54,GRID,1,"#b6ae88")
	else:
		# Glimpses of hillside and clouds through the gallery's broad brick arches.
		for x in range(-12,GRID,32):
			_rect(x,1,36,5,"#c8a177")
			_rect(x,6,36,4,"#926b58")
			_rect(x+1,10,8,46,"#a7785c")
			_rect(x+1,10,2,47,"#cba076")
			_rect(x-1,47,12,4,"#b58866")
			_rect(x-2,51,14,4,"#d0a779")
			for i in 5:
				var width := 6-i
				_rect(x+8,10+i*2,width,2,"#b48b68")
				_rect(x+28-width,10+i*2,width,2,"#b48b68")
			for y in range(17,47,6):
				_rect(x+3,y,6,1,"#7e674f")
		_rect(0,55,GRID,9,"#9a765a")
	for side in [0,1]:
		var width := 115
		var start := 0 if side==0 else GRID-width
		var panel := Sprite3D.new()
		panel.name = "NorthVista"
		panel.texture = ImageTexture.create_from_image(ink.get_region(Rect2i(start,0,width,64)))
		panel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		panel.pixel_size = SPAN/GRID
		panel.position = Vector3((start+width*0.5)*panel.pixel_size-SPAN*0.5,2.03,-9.92)
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layout.add_child(panel)

func _material(color: String) -> StandardMaterial3D:
	if not palette.has(color):
		palette[color] = Art.material(Color(color),0.17)
	return palette[color]

func _group(title: String, at: Vector3, parent: Node3D = null) -> Node3D:
	var piece := Node3D.new()
	piece.name = title
	piece.position = at
	(parent if parent else layout).add_child(piece)
	return piece

func _box(parent: Node3D, x: float, y: float, z: float, w: float, h: float, d: float, color: String, turn := 0.0) -> void:
	var t := Transform3D(Basis(Vector3.FORWARD,turn).scaled_local(Vector3(w,h,d)),Vector3(x,y,z))
	if not batches.has(parent):
		batches[parent] = {}
	if not batches[parent].has(color):
		batches[parent][color] = []
	batches[parent][color].append(t)

func _bake_boxes() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	for parent in batches:
		for color in batches[parent]:
			var transforms: Array = batches[parent][color]
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = cube
			batch.instance_count = transforms.size()
			for index in transforms.size():
				batch.set_instance_transform(index,transforms[index])
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = batch
			instance.material_override = _material(color)
			parent.add_child(instance)
	batches.clear()

func _cylinder(parent: Node3D, at: Vector3, a: float, b: float, h: float, color: String, faces: int, rotation := Vector3.ZERO) -> MeshInstance3D:
	var piece := Art.cylinder(parent,at,a,b,h,_material(color),faces)
	piece.rotation = rotation
	return piece

func _hangar(x: float, z: float, width: float) -> void:
	var hall := _group("Hangar",Vector3(x,0,z))
	var edge := width*0.5
	_box(hall,0,0.75,0,width,1.50,2.15,"#606e68")
	_box(hall,0,0.69,1.085,width-0.58,1.26,0.06,"#364751")
	for i in 7:
		_box(hall,0,0.19+i*0.16,1.125,width-0.76,0.037,0.045,"#596865")
	for side in [-1,1]:
		_box(hall,side*(edge-0.16),0.69,1.18,0.25,1.38,0.23,"#a59672")
		for y in [0.18,0.42]:
			_box(hall,side*(edge-0.16),y,1.31,0.24,0.11,0.03,"#b78557")
	# Offset roof courses give the low shed its stepped barrel-vault silhouette.
	for i in 3:
		var level := 1.51 + i*0.17
		_box(hall,0,level,0,width-0.28*i,0.19,2.42-0.36*i,"#93a095" if i%2==0 else "#778a83")
	for n in range(-2,3):
		_box(hall,n*0.64,1.947,0,0.055,0.03,1.57,"#778b84")
	_box(hall,0.4,1.99,-0.18,0.69,0.09,0.55,"#6e807d")
	for s in 3:
		_box(hall,0.18+s*0.20,2.045,-0.18,0.074,0.027,0.43,"#bdc5ad")
	_box(hall,0,1.45,1.22,width+0.16,0.11,0.12,"#c8bc91")
	_box(hall,0,1.20,1.18,0.36,0.12,0.07,"#e9c985")

func _airfield() -> void:
	_hangar(-6.7,-8.75,4.25)
	_hangar(5.9,-8.85,5.0)
	for side in [-1,1]:
		for i in 8:
			var z := -7.8+i*2.2
			_box(layout,side*9.75,0.19,z,0.26,0.38,1.95,"#7c8b84")
			_box(layout,side*9.75,0.40,z,0.30,0.07,1.95,"#aeb69f")
			_box(layout,side*9.75,0.40,z+0.5,0.32,0.08,0.24,"#d1ae72")
	# Four low fixtures on each shoulder chase toward the landing strip.
	for i in 6:
		var z := 6.8-i*2.66
		var bank := _group("ThresholdLights",Vector3(0,0,z))
		signal_groups.append(bank)
		for x in [-7.2,-1.23]:
			_box(layout,x,0.075,z,0.25,0.10,0.31,"#58635f")
			_box(layout,x,0.136,z,0.12,0.035,0.19,"#789699")
			_box(bank,x,0.166,0,0.10,0.042,0.18,"#b7d7d2")
	var tower := _group("RadarTower",Vector3(8.50,0,-5.25))
	_box(tower,0,0.18,0,1.55,0.36,1.35,"#687874")
	for x in [-0.50,0.50]:
		_box(tower,x,1.10,0,0.11,1.60,0.13,"#aa9e7e")
	_box(tower,0,1.14,0,0.10,1.72,0.11,"#889080",0.52)
	_box(tower,0,1.13,0,0.10,1.72,0.11,"#889080",-0.52)
	_box(tower,0,2.03,0,1.54,0.17,1.35,"#adac91")
	_cylinder(tower,Vector3(0,2.26,0),0.21,0.30,0.46,"#4b6166",8)
	radar = _group("Antenna",Vector3(0,2.67,0),tower)
	for n in range(-3,4):
		var dip := absi(n)*0.052
		_box(radar,n*0.215,-dip,dip,0.19,0.53-dip,0.08,"#b2b9a9")
		_box(radar,n*0.215,0.12-dip,dip+0.062,0.09,0.12,0.05,"#778987")
	_box(radar,0,0.04,0.24,0.10,0.09,0.44,"#d4ba85")
	var mast := _group("WindIndicator",Vector3(-8.72,0,-2.2))
	_cylinder(mast,Vector3(0,1.05,0),0.066,0.081,2.10,"#b0b5a1",8)
	windsock = _group("Windsock",Vector3(0,2.0,0),mast)
	for i in 5:
		var radius := 0.23-i*0.031
		_cylinder(windsock,Vector3(0.21+i*0.26,0,0),radius,radius-0.026,0.28,"#c16d48" if i%2==0 else "#dfcfaa",8,Vector3(0,0,PI*0.5))
	var tractor := _group("TowTractor",Vector3(7.72,0,4.35))
	tractor.rotation.y = -0.28
	_box(tractor,0,0.36,0,1.12,0.37,1.90,"#8a735a")
	_box(tractor,0,0.63,0.39,1.16,0.33,1.06,"#c89755")
	_box(tractor,0,0.57,-0.57,0.99,0.24,0.74,"#657875")
	_box(tractor,0,0.80,-0.78,0.68,0.46,0.18,"#526562")
	_box(tractor,0,1.41,-0.35,1.14,0.11,1.04,"#b4ae88")
	for x in [-0.46,0.46]:
		_box(tractor,x,1.06,-0.73,0.06,0.65,0.07,"#71817a")
		_box(tractor,x,1.06,0.04,0.06,0.65,0.07,"#71817a")
		_box(tractor,x,0.65,0.93,0.18,0.10,0.04,"#ebd19b")
		for z in [-0.63,0.59]:
			_cylinder(tractor,Vector3(x*1.23,0.27,z),0.23,0.23,0.17,"#3b484c",8,Vector3(0,0,PI*0.5))
	_box(tractor,0,0.29,-1.30,0.10,0.09,0.72,"#77827a")
	_box(tractor,0,0.34,-2.15,1.15,0.16,1.12,"#6d7873")
	for x in [-0.30,0.30]:
		_box(tractor,x,0.60,-2.15,0.51,0.39,0.85,"#ac9672")
		_box(tractor,x,0.81,-2.15,0.085,0.033,0.85,"#7a7e69")

func _brick_bank(x: float, z: float, length: float, direction: int, height: int) -> void:
	var wall := _group("Brickwork",Vector3(x,0,z))
	if direction:
		wall.rotation.y = PI*0.5
	var tones := ["#a75e42","#bc7350","#9a5a45","#c17d54"]
	_box(wall,0,height*0.19,0,length,height*0.38,0.60,"#695348")
	for course in height:
		var offset := -0.37 if course%2 else 0.0
		for i in range(ceili(length/0.76)+1):
			var start := maxf(-length*0.5,-length*0.5+i*0.76+offset)
			var end := minf(length*0.5,-length*0.5+(i+1)*0.76+offset)
			if end-start>0.085:
				var y := course*0.38+0.19
				var center := (start+end)*0.5
				_box(wall,center,y,0,end-start-0.033,0.34,0.65,tones[posmod(i*3+course*5,4)])
				_box(wall,center,y+0.135,0.33,end-start-0.075,0.038,0.023,"#cf9062")
	_box(wall,0,height*0.38+0.04,0,length+0.08,0.10,0.74,"#b89e77")

func _waterworks() -> void:
	_brick_bank(-6.15,-9.45,7.0,0,4)
	_brick_bank(6.25,-9.45,7.0,0,3)
	_brick_bank(-9.55,0,17.6,1,2)
	_brick_bank(9.55,0,17.6,1,2)
	for i in 3:
		_brick_bank(6.56+i*0.76,-7.47,0.76,0,i+1)
	for side in [-1,1]:
		_brick_bank(side*7.0,9.45,4.6,0,1)
	# A working pump feeds the blue channel. Its wheel and pipe are attached to the bank.
	var pump := _group("Pump", Vector3(-6.6,0,-8.20))
	_box(pump,0,0.22,0,2.35,0.44,1.42,"#766f5b")
	_box(pump,0,0.82,0,1.55,0.83,0.92,"#4e716c")
	_box(pump,0,1.27,0,1.70,0.14,1.04,"#8ea18c")
	_cylinder(pump,Vector3(0,0.86,0.52),0.55,0.55,0.17,"#605c54",12,Vector3(PI*0.5,0,0))
	flywheel = _group("Flywheel",Vector3(0,0.86,0.66),pump)
	var rim := Art.ring(flywheel,Vector3.ZERO,0.51,0.115,_material("#bd7954"))
	rim.rotation.x = PI*0.5
	for i in 3:
		_box(flywheel,0,0,0.01,0.86,0.085,0.07,"#ca8c60",i*PI/3.0)
	_cylinder(flywheel,Vector3(0,0,0.09),0.12,0.12,0.13,"#ddac68",8,Vector3(PI*0.5,0,0))
	# Blue return main follows the east boundary. Its elbows have flanges and iron straps.
	var conduit := _group("ReturnMain",Vector3(8.57,0,0))
	_cylinder(conduit,Vector3(0,0.73,-0.4),0.29,0.29,12.0,"#537b78",8,Vector3(PI*0.5,0,0))
	for z in [-6.33,-3.5,0.20,3.4,5.51]:
		_cylinder(conduit,Vector3(0,0.73,z),0.36,0.36,0.17,"#93a78e",8,Vector3(PI*0.5,0,0))
		_box(conduit,0,0.31,z,0.59,0.57,0.34,"#8d6a50")
	for z in [-6.5,5.7]:
		_box(conduit,0,0.58,z,0.57,0.68,0.66,"#547c77")
		_box(conduit,0,0.20,z,0.75,0.22,0.78,"#899882")
	# Moving water marks stay in the channel and pass underneath both stone bridges.
	for i in 12:
		var p := _group("Current",Vector3(0,0,0))
		water_bands.append(p)
		var x := -7.7 + (i%3)*0.57
		_box(p,x,0.030,0,0.55+(i%2)*0.20,0.006,0.062,"#71a5a4")
		_box(p,x+0.32,0.030,-0.072,0.23,0.006,0.055,"#578e97")
	# The bridge deck sits just above those animated highlights.
	for z in [-4.35,5.65]:
		for i in 6:
			var x := -8.61+i*0.69
			_box(layout,x,0.049,z,0.66,0.024,1.35,"#b99a74" if i%3 else "#a98a69")
			_box(layout,x,0.068,z-0.60,0.60,0.010,0.09,"#ccb087")
