extends Node3D

const RELAY := preload("res://assets/stage_action/relay-bank.png")
const SWITCHYARD := preload("res://assets/stage_action/switchyard.png")
const SCENERY := preload("res://assets/stage_action/scenery.png")
const SPAN := Vector2(21.4, 20.64)
const FLOOR_Y := 0.001

var stage_slot := -1
var scenery_root: Node3D
var radar: Node3D
var lights: Array[MeshInstance3D] = []
var ripples: Array[MeshInstance3D] = []
var runners: Array[MeshInstance3D] = []
var materials := {}


func setup(slot: int) -> void:
	if is_instance_valid(scenery_root):
		remove_child(scenery_root)
		scenery_root.queue_free()
	lights.clear()
	ripples.clear()
	runners.clear()
	radar = null
	stage_slot = slot
	scenery_root = Node3D.new()
	scenery_root.name = "RelayBank" if slot == 0 else "Switchyard"
	add_child(scenery_root)
	var plane := PlaneMesh.new()
	plane.size = SPAN
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.position.y = FLOOR_Y
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.albedo_texture = RELAY if slot == 0 else SWITCHYARD
	ground.material_override = paint
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery_root.add_child(ground)
	if slot == 0:
		_build_relay()
	else:
		_build_switchyard()
	sample(0.0)


func sample(time: float) -> void:
	if stage_slot == 0:
		# A mechanically driven sweep, sampled from stage time so pause freezes it.
		radar.rotation.y = sin(time * 0.82) * 1.02
		for i in ripples.size():
			var glint := ripples[i]
			var phase := fposmod(time * 0.31 + i * 0.317, 1.0)
			glint.position.z = float(glint.get_meta(&"start_z")) + phase * 0.32
			glint.scale.x = 0.25 + sin(phase * PI) * 0.75
			glint.visible = phase > 0.08 and phase < 0.86
		for i in lights.size():
			var beat := fposmod(time + i * 0.37, 2.8)
			lights[i].visible = beat < 0.26 or (beat > 0.41 and beat < 0.53)
	elif stage_slot == 1:
		for i in runners.size():
			var phase := fposmod(time * 0.22 + float(i) * 0.25, 1.0)
			var corner := int(floor(phase * 4.0))
			var corners: PackedVector3Array = runners[i].get_meta(&"corners")
			runners[i].position = corners[corner].lerp(corners[(corner + 1) % 4], fposmod(phase * 4.0, 1.0))
		for i in lights.size():
			lights[i].visible = (int(floor(time * 3.0)) + i) % 7 < 3


func _build_relay() -> void:
	_billboard(0, Vector3(-5.75, 0, -9.23), 0.045)
	_billboard(1, Vector3(6.95, 0, -9.30), 0.047)
	_billboard(1, Vector3(-9.60, 0, -4.70), 0.027, true)
	_billboard(1, Vector3(9.55, 0, 3.67), 0.028)
	# Riprap and wooden mooring piles mark the canal without blocking its crossings.
	for side in [-1.0, 1.0]:
		for z: float in [-6.72, -1.75, 4.7, 7.92]:
			var x: float = side * 9.86
			_box(scenery_root, Vector3(x, 0.26, z), Vector3(0.31, 0.52, 0.32), "#525246")
			_box(scenery_root, Vector3(x, 0.43, z), Vector3(0.34, 0.10, 0.35), "#92907a")
			_box(scenery_root, Vector3(x, 0.55, z), Vector3(0.27, 0.07, 0.30), "#74775b")
		for i in 7:
			var z := -8.25 + i * 2.52
			var x: float = side * (9.10 + 0.52 * absf(sin(i * 1.72)))
			var glint := _box(scenery_root, Vector3(x, 0.011, z), Vector3(0.41 + 0.30 * absf(cos(i)), 0.008, 0.039), "#4a7370")
			glint.set_meta(&"start_z", z)
			ripples.append(glint)
	# A scanning grid antenna: lattice texture stays readable edge-on and face-on.
	var base := Vector3(8.50, 0, -7.45)
	_box(scenery_root, base + Vector3.UP * 0.22, Vector3(1.30, 0.44, 1.12), "#58645c")
	_box(scenery_root, base + Vector3.UP * 0.97, Vector3(0.27, 1.56, 0.29), "#8a9079")
	_box(scenery_root, base + Vector3.UP * 1.76, Vector3(0.60, 0.28, 0.48), "#454f4d")
	radar = Node3D.new()
	radar.position = base + Vector3.UP * 1.98
	scenery_root.add_child(radar)
	radar.rotation.x = -0.17
	for j in 7:
		var x := (j - 3) * 0.21
		var y := 0.04 + absf(x) * 0.30
		_box(radar, Vector3(x, y, -0.11 + x * x * 0.50), Vector3(0.060, 0.69 - absf(x) * 0.35, 0.075), "#9ea78d")
	for y: float in [-0.15, 0.12, 0.32]:
		_box(radar, Vector3(0, y, 0.03), Vector3(1.38 if y < 0.3 else 1.16, 0.067, 0.06), "#b4b395")
	_box(radar, Vector3(0, 0, 0.30), Vector3(0.06, 0.06, 0.58), "#7e8477")
	_box(radar, Vector3(0, 0, 0.57), Vector3(0.16, 0.13, 0.14), "#d39966")
	for x: float in [-2.95, 2.95]:
		_box(scenery_root, Vector3(x, 0.36, -9.53), Vector3(0.19, 0.72, 0.22), "#6c745f")
		_box(scenery_root, Vector3(x, 0.81, -9.53), Vector3(0.33, 0.20, 0.33), "#685c4c")
		lights.append(_box(scenery_root, Vector3(x, 0.85, -9.51), Vector3(0.26, 0.12, 0.29), "#e1a974"))


func _build_switchyard() -> void:
	_billboard(2, Vector3(-6.0, 0, -9.70), 0.046)
	_billboard(3, Vector3(6.0, 0, -9.70), 0.046)
	# Four short L-shaped barriers occupy the outer rails; the central circuit is open.
	for flip_x in [false, true]:
		for flip_z in [false, true]:
			var path := [Vector2(64, 129), Vector2(64, 108), Vector2(80, 108), Vector2(80, 77)]
			for i in range(path.size() - 1):
				var a := _grid(path[i], flip_x, flip_z)
				var b := _grid(path[i + 1], flip_x, flip_z)
				_maze_wall(a, b)
			var loop := PackedVector3Array()
			for point: Vector2 in [Vector2(22, 18), Vector2(121, 18), Vector2(121, 36), Vector2(22, 36)]:
				loop.append(_grid(point, flip_x, flip_z) + Vector3.UP * 0.052)
			var runner := _box(scenery_root, loop[0], Vector3(0.19, 0.06, 0.17), "#a7c1cd")
			runner.set_meta(&"corners", loop)
			runners.append(runner)
	# Rows of illuminated mechanical contacts, well away from the collectible route.
	for side in [-1.0, 1.0]:
		for i in 6:
			var x: float = side * (8.70 + float(i % 2) * 0.23)
			var z := -5.0 + i * 2.10
			_box(scenery_root, Vector3(x, 0.07, z), Vector3(0.40, 0.14, 0.29), "#35345a")
			lights.append(_box(scenery_root, Vector3(x, 0.15, z), Vector3(0.26, 0.035, 0.12), "#ab729c"))


func _grid(pixel: Vector2, flip_x: bool, flip_z: bool) -> Vector3:
	var uv := (pixel + Vector2(0.5, 0.5)) / 336.0 - Vector2(0.5, 0.5)
	return Vector3(uv.x * SPAN.x * (-1.0 if flip_x else 1.0), 0.0, uv.y * SPAN.y * (-1.0 if flip_z else 1.0))


func _maze_wall(a: Vector3, b: Vector3) -> void:
	var side := (b - a).abs() + Vector3(0.28, 0.37, 0.28)
	var middle := (a + b) * 0.5
	var body := StaticBody3D.new()
	body.position = middle
	body.collision_layer = 1
	body.collision_mask = 0
	scenery_root.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = side
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = side.y * 0.50
	body.add_child(collider)
	_box(body, Vector3.UP * 0.18, side, "#303761")
	_box(body, Vector3.UP * 0.37, Vector3(side.x, 0.05, side.z), "#827ca3")
	_box(body, Vector3.UP * 0.403, Vector3(side.x - 0.13, 0.018, side.z - 0.13), "#404e7c")


func _billboard(cell: int, at: Vector3, pixel_size: float, flipped := false) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = SCENERY
	sprite.region_enabled = true
	sprite.region_rect = Rect2(cell * 128, 0, 128, 112)
	sprite.pixel_size = pixel_size
	sprite.position = at + Vector3.UP * (50.0 * pixel_size)
	sprite.flip_h = flipped
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery_root.add_child(sprite)


func _box(parent: Node3D, at: Vector3, size: Vector3, tint: String) -> MeshInstance3D:
	if not materials.has(tint):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color(tint)
		materials[tint] = paint
	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.position = at
	mesh.mesh = box
	mesh.material_override = materials[tint]
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh
