extends RefCounted

const Art = preload("res://scripts/art.gd")
const Transfer = preload("res://assets/arcade/comet-transfer.png")
const ScreenArt = preload("res://scripts/cabinet_art.gd")

# Cabinet cross-section in depth/height coordinates, front first after the plinth.
const EDGE := [
	Vector2(-0.60,0.07), Vector2(0.46,0.07), Vector2(0.53,0.15),
	Vector2(0.53,1.01), Vector2(0.73,1.12), Vector2(0.73,1.26),
	Vector2(0.31,1.38), Vector2(0.04,2.11), Vector2(0.36,2.25),
	Vector2(0.40,2.32), Vector2(0.40,2.61), Vector2(0.28,2.67),
	Vector2(-0.57,2.67), Vector2(-0.68,2.53), Vector2(-0.68,0.18)
]

static func _print(texture: Texture2D, lit: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.roughness = 0.82
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if lit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

static func _face(parent: Node3D, position: Vector3, extent: Vector2, surface: Material) -> MeshInstance3D:
	var plate := QuadMesh.new()
	plate.size = extent
	return Art.mesh(parent, plate, position, surface)

static func _case(parent: Node3D, finish: Material, cladding: Material, rail: Material) -> void:
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices := Geometry2D.triangulate_polygon(PackedVector2Array(EDGE))
	for s in [-1.0, 1.0]:
		for i in indices:
			var point: Vector2 = EDGE[i]
			face.set_normal(Vector3(s,0,0))
			face.set_uv(Vector2((point.x+0.68)/1.41, 1.0-point.y/2.67))
			face.add_vertex(Vector3(s*0.76,point.y,point.x))
	Art.mesh(parent,face.commit(),Vector3.ZERO,cladding)
	for i in EDGE.size():
		var a: Vector2 = EDGE[i]
		var b: Vector2 = EDGE[(i+1)%EDGE.size()]
		var mid := (a+b)*0.5
		var panel := Art.box(parent,Vector3(0,mid.y,mid.x),Vector3(1.52,0.035,a.distance_to(b)),finish)
		panel.rotation.x = -atan2(b.y-a.y,b.x-a.x)
		for s in [-1.0,1.0]:
			Art.strut(parent,Vector3(s*0.762,a.y,a.x),Vector3(s*0.762,b.y,b.x),0.027,rail)

static func make(parent: Node3D, x: float, nameplate: String, tint: Color, slot: int, flagship: bool) -> Node3D:
	var cab := Node3D.new()
	parent.add_child(cab)
	cab.position = Vector3(x,0,-1.35)
	var finish := Art.material(Color("#263335") if flagship else tint.darkened(0.44))
	var rail := Art.material(Color("#ae8158") if flagship else tint.lightened(0.08),0,0.24)
	var black := Art.material(Color("#151f22"),0,0.15)
	var metal := Art.material(Color("#93918a"),0,0.42)
	var red := Art.material(Color("#cb533e") if flagship else tint,0,0.12)
	var cheek := _print(Transfer,false) if flagship else Art.material(tint.darkened(0.31))
	cheek.cull_mode = BaseMaterial3D.CULL_DISABLED
	_case(cab,finish,cheek,rail)
	Art.box(cab,Vector3(0,0.055,-0.04),Vector3(1.43,0.11,1.02),black)
	var monitor := Node3D.new()
	cab.add_child(monitor)
	monitor.position = Vector3(0,1.75,0.195)
	monitor.rotation.x = deg_to_rad(-20.3)
	Art.box(monitor,Vector3.ZERO,Vector3(1.43,0.74,0.075),black)
	var image := _print(ScreenArt.make(slot),true)
	image.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var tube := _face(monitor,Vector3(0,0,0.044),Vector2(1.06,0.65),image)
	tube.name = "Glass"
	monitor.name = "Monitor"
	var letters := Label3D.new()
	letters.name = "Marquee"
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Trebuchet MS", "Verdana"])
	face.font_weight = 700
	letters.font = face
	letters.font_size = 64
	letters.line_spacing = -8.0
	var two_lines := nameplate.length() > 13 and " " in nameplate
	letters.text = nameplate.replace(" ", "\n") if two_lines else nameplate
	if two_lines:
		Art.box(cab,Vector3(0,2.54,0.384),Vector3(1.52,0.44,0.115),finish)
		Art.box(cab,Vector3(0,2.756,0.395),Vector3(1.51,0.016,0.116),rail)
	var measured := face.get_multiline_string_size(letters.text, HORIZONTAL_ALIGNMENT_CENTER, -1, letters.font_size)
	letters.pixel_size = minf(1.36 / measured.x, (0.416 if two_lines else 0.302) / measured.y)
	letters.outline_size = 2
	letters.outline_modulate = Color("#222328")
	letters.modulate = Color("#fff0c8") if flagship else tint.lightened(0.73)
	letters.position = Vector3(0,2.54,0.451) if two_lines else Vector3(0,2.466,0.427)
	cab.add_child(letters)
	Art.cylinder(cab,Vector3(-0.40,1.36,0.49),0.105,0.12,0.042,black,16)
	var stick := Node3D.new()
	stick.name = "Stick"
	stick.position = Vector3(-0.40,1.36,0.49)
	cab.add_child(stick)
	Art.cylinder(stick,Vector3.UP*0.07,0.026,0.026,0.15,metal)
	Art.orb(stick,Vector3.UP*0.165,0.077,red,16)
	for button in [Vector3(0.14,1.344,0.50),Vector3(0.34,1.357,0.44)]:
		Art.cylinder(cab,button,0.085,0.09,0.027,black,16)
		Art.cylinder(cab,button+Vector3.UP*0.017,0.067,0.067,0.030,red,16)
	Art.box(cab,Vector3(0.09,0.62,0.557),Vector3(0.66,0.59,0.035),black)
	Art.box(cab,Vector3(0.24,0.77,0.588),Vector3(0.13,0.20,0.028),metal)
	Art.box(cab,Vector3(0.24,0.79,0.606),Vector3(0.024,0.105,0.012),black)
	Art.box(cab,Vector3(0.24,0.473,0.586),Vector3(0.16,0.090,0.028),finish)
	if flagship:
		var clip := Art.material(Color("#dba86d"),0,0.46)
		Art.box(cab,Vector3(0.781,1.52,0.115),Vector3(0.041,0.19,0.22),black)
		Art.strut(cab,Vector3(0.818,1.45,0.14),Vector3(0.838,1.58,0.17),0.035,clip)
		for y in [0.415,0.827]:
			for px in [-0.18,0.36]:
				Art.box(cab,Vector3(px,y,0.579),Vector3(0.021,0.021,0.012),metal)
	return cab
