extends Node3D

const Art = preload("res://scripts/art.gd")
const ROAD = preload("res://assets/stage_ring/coast-road.png")
const BAY = preload("res://assets/stage_ring/coast-bay.png")
const MATS = preload("res://assets/stage_ring/dojo-mats.png")
const GARDEN = preload("res://assets/stage_ring/dojo-garden.png")

var stage_slot := -1
var scenery: Node3D
var palms: Array[Node3D] = []
var boats: Array[Node3D] = []
var curtains: Array[Node3D] = []
var chimes: Array[Node3D] = []

func setup(slot: int) -> void:
	if stage_slot == slot and scenery:
		return
	if scenery:
		remove_child(scenery)
		scenery.queue_free()
	palms.clear()
	boats.clear()
	curtains.clear()
	chimes.clear()
	stage_slot = slot
	scenery = Node3D.new()
	scenery.name = "Scenery"
	add_child(scenery)
	match slot:
		2: _coast()
		3: _dojo()
	sample(0.0)

func sample(time: float) -> void:
	for i in palms.size():
		var gust := time * 1.14 + i * 0.78
		palms[i].rotation.z = 0.045 + 0.11 * sin(gust) + 0.026 * sin(gust * 2.7)
		palms[i].rotation.x = 0.055 * cos(gust * 0.83)
	for i in boats.size():
		var tide := time * 0.30 + i * 2.1
		var side := -1.0 if i == 0 else 1.0
		boats[i].position = Vector3(side * 5.85 + 1.35 * sin(tide), 0.94 + 0.052 * sin(tide * 5.6), -8.89)
		boats[i].rotation.z = 0.064 * sin(tide * 5.6 + 0.4)
	for i in curtains.size():
		var breeze := time * 1.55 + i * 0.46
		curtains[i].rotation.x = -0.14 + 0.17 * sin(breeze) + 0.04 * sin(breeze * 2.2)
		curtains[i].rotation.z = 0.045 * sin(breeze * 0.75)
	for i in chimes.size():
		var breeze := time * 2.0 + i * 2.3
		chimes[i].rotation.z = 0.13 * sin(breeze) + 0.042 * sin(breeze * 2.1)
		chimes[i].rotation.x = 0.12 * sin(breeze * 0.83)

func _paper(texture: Texture2D, bright: bool) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = texture
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.texture_repeat = false
	paint.roughness = 1.0
	if bright:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return paint

func _panel(parent: Node3D, at: Vector3, size: Vector2, surface: Material) -> MeshInstance3D:
	var sheet := QuadMesh.new()
	sheet.size = size
	var result := Art.mesh(parent, sheet, at, surface)
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return result

func _floor(texture: Texture2D, dye: Color) -> void:
	var paint := _paper(texture, false)
	paint.albedo_color = dye
	var floor_piece := _panel(scenery, Vector3(0, 0.006, 0), Vector2(18.2, 18.2), paint)
	floor_piece.name = "Floor"
	floor_piece.rotation.x = -PI * 0.5

func _background(texture: Texture2D, height: float) -> void:
	# Two openings show different portions of the same horizon. The north gate stays open between them.
	for side: int in [-1, 1]:
		var scene_paint := _paper(texture, true)
		scene_paint.uv1_scale.x = 0.43
		scene_paint.uv1_offset.x = 0.0 if side == -1 else 0.57
		_panel(scenery, Vector3(side * 5.92, height * 0.5 + 0.07, -9.04), Vector2(6.48, height), scene_paint)

func _facets(points: PackedVector3Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, points.size(), 3):
		var normal := (points[i + 2] - points[i]).cross(points[i + 1] - points[i]).normalized()
		for point in [points[i], points[i + 1], points[i + 2]]:
			tool.set_normal(normal)
			tool.add_vertex(point)
	return tool.commit()

func _both_sides(color: Color) -> StandardMaterial3D:
	var mat := Art.material(color)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func _coast() -> void:
	_floor(ROAD, Color("#d4c9c0"))
	_background(BAY, 3.36)
	var iron := Art.material(Color("#68838a"), 0.0, 0.29)
	var enamel := Art.material(Color("#c6c9b7"), 0.0, 0.13)
	var red := Art.material(Color("#cd7058"))
	var sea_wall := Art.material(Color("#b8ac8e"))
	for side: int in [-1, 1]:
		var x := side * 8.83
		Art.box(scenery, Vector3(x, 0.26, 0), Vector3(0.15, 0.14, 17.4), iron)
		Art.box(scenery, Vector3(x, 0.54, 0), Vector3(0.18, 0.12, 17.4), enamel)
		for post in 7:
			var z := -8.48 + post * 2.82
			Art.box(scenery, Vector3(x, 0.29, z), Vector3(0.16, 0.58, 0.20), iron)
			Art.box(scenery, Vector3(x - side * 0.095, 0.55, z), Vector3(0.041, 0.088, 0.22), red)
		Art.box(scenery, Vector3(side * 5.92, 0.17, -8.96), Vector3(6.49, 0.34, 0.25), sea_wall)
		Art.box(scenery, Vector3(side * 5.92, 0.35, -8.96), Vector3(6.56, 0.08, 0.36), enamel)
	var bark := Art.material(Color("#9b7960"))
	var collar := Art.material(Color("#695d53"))
	var leaf_colors: Array[Material] = [
		_both_sides(Color("#348977")), _both_sides(Color("#669963")), _both_sides(Color("#477f69")),
	]
	var frond := _palm_frond()
	_palm(Vector3(-8.23, 0, -5.85), 1.04, 0.78, bark, collar, frond, leaf_colors)
	_palm(Vector3(8.25, 0, -5.15), 0.87, 2.11, bark, collar, frond, leaf_colors)
	_palm(Vector3(-8.31, 0, 3.85), 0.77, 2.88, bark, collar, frond, leaf_colors)
	_palm(Vector3(8.38, 0, 5.10), 0.69, 0.15, bark, collar, frond, leaf_colors)
	_sailboat(1.0, Art.material(Color("#fff0c7")), Art.material(Color("#c66d54")))
	_sailboat(0.72, Art.material(Color("#e1d7c2")), Art.material(Color("#669b9e")))

func _palm_frond() -> ArrayMesh:
	# Each leaflet tapers to a separate tip along a folded spine.
	var points := PackedVector3Array()
	for i in 5:
		var t := i / 5.0
		var end_t := (i + 1) / 5.0
		var spread := 0.10 + 0.19 * sin((0.11 + t * 0.85) * PI)
		var mid := Vector3(t * 1.68, sin(t * PI) * 0.28 - t * t * 0.49, 0)
		var end := Vector3(end_t * 1.68, sin(end_t * PI) * 0.28 - end_t * end_t * 0.49, 0)
		for s: int in [-1, 1]:
			var shoulder := mid + Vector3(0.07, -0.05, s * spread * 0.72)
			var tip := end + Vector3(0.09, -0.08, s * spread)
			points.append_array(PackedVector3Array([mid, shoulder, tip, mid, tip, end]))
	return _facets(points)

func _palm(at: Vector3, size: float, turn: float, bark: Material, ribs: Material, frond: Mesh, leaf_colors: Array[Material]) -> void:
	var tree := Node3D.new()
	scenery.add_child(tree)
	tree.position = at
	tree.scale = Vector3.ONE * size
	tree.rotation.y = turn
	for i in 5:
		var h := 0.52
		var center := Vector3(0.019 * i * i, h * (i + 0.5), 0)
		var segment := Art.cylinder(tree, center, 0.14 - i * 0.012, 0.165 - i * 0.012, h * 1.06, bark, 8)
		segment.rotation.z = -(0.035 + i * 0.064)
		var rib := Art.cylinder(tree, center + Vector3.UP * 0.21, 0.15 - 0.012 * i, 0.16 - 0.012 * i, 0.095, ribs, 8)
		rib.rotation.z = segment.rotation.z
	var crown := Node3D.new()
	tree.add_child(crown)
	crown.position = Vector3(0.37, 2.58, 0)
	palms.append(crown)
	for i in 9:
		var blade := Art.mesh(crown, frond, Vector3.ZERO, leaf_colors[i % 3])
		blade.rotation.y = i * TAU / 9.0 + (i % 2) * 0.10
		blade.rotation.z = 0.11 if i % 3 == 0 else -0.17
		blade.scale = Vector3.ONE * (0.80 + (i % 3) * 0.13)

func _sailboat(size: float, canvas: StandardMaterial3D, pennant: StandardMaterial3D) -> void:
	var boat := Node3D.new()
	scenery.add_child(boat)
	boat.scale = Vector3.ONE * size
	boats.append(boat)
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	pennant.cull_mode = BaseMaterial3D.CULL_DISABLED
	canvas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pennant.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var hull := _both_sides(Color("#554c51"))
	var hull_points := PackedVector3Array([Vector3(-0.47, 0.09, 0), Vector3(0.5, 0.09, 0), Vector3(0.29, -0.055, 0),
			Vector3(-0.47, 0.09, 0), Vector3(0.29, -0.055, 0), Vector3(-0.28, -0.055, 0)])
	Art.mesh(boat, _facets(hull_points), Vector3.ZERO, hull)
	Art.box(boat, Vector3(-0.045, 0.53, 0), Vector3(0.025, 0.89, 0.025), hull)
	Art.mesh(boat, _facets(PackedVector3Array([Vector3(-0.075,0.94,0), Vector3(-0.075,0.15,0), Vector3(-0.49,0.18,0)])), Vector3.ZERO, canvas)
	Art.mesh(boat, _facets(PackedVector3Array([Vector3(-0.012,0.74,0), Vector3(0.012,0.18,0), Vector3(0.38,0.17,0)])), Vector3.ZERO, pennant)

func _dojo() -> void:
	_floor(MATS, Color("#aa967f"))
	_background(GARDEN, 3.08)
	var timber := Art.material(Color("#704d45"))
	var redwood := Art.material(Color("#9b6f56"))
	var dark := Art.material(Color("#4c4548"))
	var paper := Art.material(Color("#ded7ba"), 0.12)
	var indigo := _both_sides(Color("#435868"))
	var silk := Art.material(Color("#d3c7a6"), 0.08)
	for side: int in [-1, 1]:
		var x := side * 5.92
		for jamb in [-3.19, 3.19]:
			Art.box(scenery, Vector3(x + jamb, 1.57, -8.87), Vector3(0.19, 3.14, 0.23), timber)
		Art.box(scenery, Vector3(x, 0.27, -8.88), Vector3(6.55, 0.54, 0.32), redwood)
		Art.box(scenery, Vector3(x, 0.57, -8.84), Vector3(6.65, 0.11, 0.42), dark)
		Art.box(scenery, Vector3(x, 3.1, -8.91), Vector3(6.65, 0.19, 0.34), redwood)
		Art.box(scenery, Vector3(x, 3.29, -9.02), Vector3(6.81, 0.12, 0.78), dark)
		var shutter_x := x + side * 2.16
		Art.box(scenery, Vector3(shutter_x, 1.80, -8.87), Vector3(1.78, 2.44, 0.08), paper)
		for mullion in 3:
			Art.box(scenery, Vector3(shutter_x + (mullion - 1) * 0.85, 1.80, -8.805), Vector3(0.066, 2.46, 0.06), timber)
		for rung in 4:
			Art.box(scenery, Vector3(shutter_x, 0.85 + rung * 0.64, -8.80), Vector3(1.78, 0.055, 0.072), timber)
		var cloth_at := Vector3(x - side * 2.07, 2.99, -8.71)
		for strip in 3:
			_curtain(cloth_at + Vector3((strip - 1) * 0.58, 0, 0), strip, indigo, silk)
		_chime(Vector3(x + side * 0.41, 3.0, -8.60), dark, silk, redwood)
		Art.box(scenery, Vector3(side * 8.83, 0.14, -0.32), Vector3(0.33, 0.28, 16.60), timber)
		for post in 5:
			var z := -8.25 + post * 3.97
			Art.box(scenery, Vector3(side * 8.83, 0.45, z), Vector3(0.19, 0.87, 0.22), redwood)
		Art.box(scenery, Vector3(side * 8.83, 0.79, -0.32), Vector3(0.19, 0.12, 16.6), redwood)
	_drums(Vector3(-8.05, 0, -2.95), timber, dark, paper)
	_drums(Vector3(8.11, 0, 3.62), timber, dark, paper)

func _curtain(at: Vector3, strip: int, cloth: Material, silk: Material) -> void:
	var flap := Node3D.new()
	scenery.add_child(flap)
	flap.position = at
	curtains.append(flap)
	var length := 0.85 if strip != 1 else 0.95
	Art.box(flap, Vector3(0, -length * 0.5, 0), Vector3(0.55, length, 0.036), cloth)
	Art.box(flap, Vector3(0, -length + 0.095, 0.022), Vector3(0.55, 0.046, 0.012), silk)
	if strip == 1:
		var stitch := Art.box(flap, Vector3(0, -0.4, 0.026), Vector3(0.19, 0.19, 0.016), silk)
		stitch.rotation.z = PI * 0.25

func _chime(at: Vector3, bronze: Material, paper: Material, wood: Material) -> void:
	var bell := Node3D.new()
	scenery.add_child(bell)
	bell.position = at
	chimes.append(bell)
	Art.box(bell, Vector3(0, -0.15, 0), Vector3(0.022, 0.30, 0.022), wood)
	Art.cylinder(bell, Vector3(0, -0.39, 0), 0.095, 0.21, 0.22, bronze, 8)
	Art.box(bell, Vector3(0, -0.59, 0), Vector3(0.025, 0.23, 0.025), wood)
	var tag := Art.box(bell, Vector3(0, -0.87, 0), Vector3(0.15, 0.39, 0.03), paper)
	tag.rotation.z = 0.11

func _drums(at: Vector3, timber: Material, rim: Material, skin: Material) -> void:
	var drum := Node3D.new()
	scenery.add_child(drum)
	drum.position = at
	drum.rotation.y = 0.52 if at.x < 0.0 else -0.64
	for side: int in [-1, 1]:
		Art.strut(drum, Vector3(side * 0.46, 0.04, -0.47), Vector3(side * 0.46, 0.90, 0.40), 0.12, timber)
		Art.strut(drum, Vector3(side * 0.46, 0.04, 0.47), Vector3(side * 0.46, 0.90, -0.40), 0.12, timber)
	var lacquer := Art.material(Color("#ac6451"))
	for side: int in [-1, 1]:
		var shell := Art.cylinder(drum, Vector3(0, 1.01, side * 0.20), 0.49 if side > 0 else 0.58, 0.58 if side > 0 else 0.49, 0.42, lacquer, 16)
		shell.rotation.x = PI * 0.5
		var band := Art.cylinder(drum, Vector3(0, 1.01, side * 0.39), 0.51, 0.51, 0.08, rim, 16)
		band.rotation.x = PI * 0.5
		var face := Art.cylinder(drum, Vector3(0, 1.01, side * 0.438), 0.46, 0.46, 0.026, skin, 16)
		face.rotation.x = PI * 0.5
	for i in 10:
		var angle := i * TAU / 10.0
		Art.box(drum, Vector3(cos(angle) * 0.39, 1.01 + sin(angle) * 0.39, 0.458), Vector3(0.044, 0.044, 0.025), rim)
