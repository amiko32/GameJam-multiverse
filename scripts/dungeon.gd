extends Node3D

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/codex_data.gd")
const FLAGSTONES = preload("res://assets/textures/slate-flagstones.png")
const MASONRY = preload("res://assets/textures/basalt-masonry.png")
const PAVING = preload("res://shaders/flagstones.gdshader")
const STAGE_SCRIPTS := [
	"res://scripts/stage_action.gd", "res://scripts/stage_ring.gd", "res://scripts/stage_sky.gd",
]
var stages: Dictionary[int, Node3D] = {}
var active_stage: Node3D
var stage_clock := 0.0

var gates: Array[StaticBody3D] = []
var exit_marks: Dictionary = {}
var stone: Material
var trim: Material
var metal: Material
var rubble := PrismMesh.new()

func _ready() -> void:
	stone = _stone(MASONRY, Color("#f1f4ff"), Vector3(5.4, 2.35, 5.4), 1.32)
	var coping := Art.forged(Color("#a7b7c7"), 0.17)
	coping.set_shader_parameter("repeat_size", Vector3(2.6, 2.6, 2.6))
	trim = coping
	metal = Art.forged(Color("#c3a27a"))
	rubble.size = Vector3.ONE
	rubble.left_to_right = 0.26
	var rng := RandomNumberGenerator.new()
	rng.seed = 90613
	for i in Data.ROOMS.size():
		_build_room(i, rng)
		if i > 0:
			_passage(i)
			_gate(i)
	for i in gates.size():
		set_gate(i + 1, false)
	enter_stage(0)

func enter_stage(index: int) -> void:
	# The next room can be seen through the north gate before the player crosses it.
	for old: int in stages.keys():
		if old != index and old != index + 1:
			stages[old].queue_free()
			stages.erase(old)
	for next in range(index, mini(index + 2, Data.ROOMS.size())):
		if stages.has(next):
			continue
		var layout: Dictionary = Data.ROOMS[next]
		var slot: int = layout.guest
		var stage_script: GDScript = load(STAGE_SCRIPTS[slot / 2])
		var stage: Node3D = stage_script.new()
		stage.name = "Stage%d" % next
		stage.position = Data.center(next)
		add_child(stage)
		stage.setup(slot)
		stage.sample(0.0)
		stages[next] = stage
	active_stage = stages.get(index)
	stage_clock = 0.0
	advance_stage(0)

func advance_stage(delta: float) -> void:
	if active_stage:
		stage_clock += delta
		active_stage.sample(stage_clock)

func set_gate(room: int, opened: bool) -> void:
	if room < 1 or room > gates.size():
		return
	var gate := gates[room - 1]
	gate.collision_layer = 0 if opened else 1
	gate.get_node("Bars").visible = not opened
	if exit_marks.has(room - 1):
		exit_marks[room - 1].visible = opened

func _build_room(index: int, rng: RandomNumberGenerator) -> void:
	var room := Node3D.new()
	room.name = "Chamber%d" % index
	room.position = Data.center(index)
	add_child(room)
	var tone: Color = Data.tint(index)
	var ink := Art.material(Color("#9b876a").lerp(tone, 0.16), 0.06, 0.38)
	var stone_floor := _floor(index)
	Art.box(room, Vector3(0, -0.55, 0), Vector3(22.5, 0.9, 21.9), stone)
	Art.box(room, Vector3(0, -0.09, 0), Vector3(21.5, 0.16, 20.7), stone_floor)
	for side in [-1, 1]:
		var x: float = side * 10.6
		_wall(room, Vector3(x, 0, 0), Vector3(0.94, 1.52, 21.2))
		Art.box(room, Vector3(x - side * 0.73, 0.014, 0), Vector3(0.04, 0.018, 18.1), ink)
		for z in [-8.1, -3.8, 3.8, 8.1]:
			_pier(room, Vector3(x - side * 0.38, 0, z), index, is_equal_approx(z, -3.8 * side))
		for z in [-9.0, 9.0]:
			Art.strut(room, Vector3(x - side * 1.7, 0.012, z), Vector3(x - side * 3.0, 0.012, z * 0.86), 0.045, ink)
	for end in [-1, 1]:
		var z: float = end * 10.45
		var closed_end: bool = (index == 0 and end == 1) or (index == Data.ROOMS.size() - 1 and end == -1)
		if closed_end:
			_wall(room, Vector3(0, 0, z), Vector3(21.6, 1.38, 0.84))
			_pier(room, Vector3(0, 0, z - end * 0.23), index, false)
		else:
			for side in [-1, 1]:
				_wall(room, Vector3(side * 6.64, 0, z), Vector3(8.45, 1.27, 0.84))
				_pier(room, Vector3(side * 2.67, 0, z), index, end < 0)
			Art.box(room, Vector3(0, 0.015, z - end * 0.35), Vector3(4.9, 0.035, 0.12), metal)
	_exit_arrows(room, index)
	for side in [-1, 1]:
		var fall := Vector3(side * 9.32, 0, rng.randf_range(-7.7, 7.7))
		for j in rng.randi_range(4, 7):
			var depth := rng.randf_range(0.06, 0.17)
			var chip := Art.mesh(room, rubble, fall + Vector3(-side * rng.randf_range(0.0, 1.15), depth * 0.5 - 0.01, rng.randf_range(-0.85, 0.85)), stone)
			chip.scale = Vector3(rng.randf_range(0.16, 0.46), depth, rng.randf_range(0.13, 0.37))
			chip.rotation.y = rng.randf_range(0.0, TAU)
	Art.light(room, Vector3(-5.6, 4.4, -4.9), tone, 1.10, 14.0)
	Art.light(room, Vector3(6.2, 3.2, 5.2), tone.lerp(Color("#ddcda9"), 0.60), 0.90, 12.5)
	if index == 0:
		_bunker_shields(room)

func _wall(room: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_mask = 0
	room.add_child(body)
	Art.collider(body, Vector3.UP * size.y * 0.5, size)
	Art.box(body, Vector3.UP * size.y * 0.48, size * Vector3(1, 0.96, 1), stone)
	var axis := Vector3.RIGHT if size.x > size.z else Vector3.BACK
	var ledge := Vector3(size.x + absf(axis.z) * 0.12, 0.14, size.z + absf(axis.x) * 0.12)
	Art.box(body, Vector3.UP * (size.y - 0.09), ledge, trim)
	var length := maxf(size.x, size.z)
	var count := maxi(1, int(length / 1.5))
	for j in count:
		var step := length / count
		var p := axis * (-length * 0.5 + (j + 0.5) * step)
		var crown_size := Vector3(step - 0.055, 0.1, size.z * 1.07) if axis.x > 0 else Vector3(size.x * 1.07, 0.1, step - 0.055)
		Art.box(body, p + Vector3.UP * size.y, crown_size, stone if j % 3 == 0 else trim)

func _pier(room: Node3D, at: Vector3, index: int, has_lantern: bool) -> void:
	Art.box(room, at + Vector3.UP * 0.21, Vector3(1.2, 0.42, 1.2), trim)
	Art.box(room, at + Vector3.UP * 0.90, Vector3(0.71, 1.66, 0.71), stone)
	Art.box(room, at + Vector3.UP * 1.67, Vector3(0.98, 0.16, 0.98), metal)
	if not has_lantern:
		Art.cylinder(room, at + Vector3.UP * 1.81, 0.42, 0.58, 0.15, stone, 4).rotation.y = PI * 0.25
		return
	var light_color := Color("#ffcf92").lerp(Data.tint(index), 0.20)
	var glass := Art.material(light_color, 1.45)
	Art.cylinder(room, at + Vector3.UP * 1.86, 0.25, 0.39, 0.24, trim, 8)
	Art.cylinder(room, at + Vector3.UP * 2.14, 0.19, 0.23, 0.34, glass, 4).rotation.y = PI * 0.25
	for side in [-1, 1]:
		Art.box(room, at + Vector3(side * 0.21, 2.15, 0), Vector3(0.055, 0.40, 0.09), metal)
	Art.cylinder(room, at + Vector3.UP * 2.37, 0.10, 0.32, 0.16, metal, 4).rotation.y = PI * 0.25
	Art.aura(room, at + Vector3.UP * 2.14, 1.08, light_color, 0.27)
	Art.light(room, at + Vector3.UP * 2.3, light_color, 0.78, 4.4)

func _exit_arrows(room: Node3D, index: int) -> void:
	if index < Data.ROOMS.size() - 1:
		var line := Art.material(Data.tint(index), 0.46)
		var arrows := Node3D.new()
		room.add_child(arrows)
		exit_marks[index] = arrows
		for z in [-6.2, -7.55, -8.9]:
			var tip := Vector3(0, 0.021, z - 0.31)
			Art.strut(arrows, tip + Vector3(-0.45, 0, 0.44), tip, 0.058, line)
			Art.strut(arrows, tip + Vector3(0.45, 0, 0.44), tip, 0.058, line)

func _bunker_shields(room: Node3D) -> void:
	# Steel bunker shields also stop the rifle tracers.
	for side in [-1, 1]:
		var shield := StaticBody3D.new()
		shield.position = Vector3(side * 5.85,0,side * 1.4)
		shield.collision_mask = 0
		room.add_child(shield)
		var size := Vector3(1.75,1.05,0.72)
		Art.collider(shield, Vector3.UP * 0.525, size)
		Art.box(shield, Vector3.UP * 0.525, size, Art.material(Color("#495962"), 0, 0.32))
		for ridge in 3:
			Art.box(shield, Vector3(-0.64 + ridge * 0.64,0.54,0.37), Vector3(0.085,1.04,0.07), metal)

func _passage(index: int) -> void:
	var hall := Node3D.new()
	hall.position = Data.center(index) + Vector3.BACK * (Data.STEP * 0.5)
	add_child(hall)
	Art.box(hall, Vector3.DOWN * 0.14, Vector3(5.6, 0.26, Data.STEP - 20.7), _floor(index))
	var line := Art.material(Data.tint(index).darkened(0.28), 0.75)
	for side in [-1, 1]:
		_wall(hall, Vector3(side * 2.88, 0, 0), Vector3(0.59, 0.92, 6.10))
		Art.box(hall, Vector3(side * 2.26, 0.009, 0), Vector3(0.055, 0.025, 5.58), line)
	for j in 4:
		var mark := Art.box(hall, Vector3(0, 0.014, j * 1.17 - 1.76), Vector3(0.20, 0.022, 0.20), line)
		mark.rotation.y = PI / 4.0

func _gate(index: int) -> void:
	var gate := StaticBody3D.new()
	gate.position = Data.center(index) + Vector3.BACK * 10.43
	gate.collision_mask = 0
	add_child(gate)
	gates.append(gate)
	var bars := Node3D.new()
	bars.name = "Bars"
	gate.add_child(bars)
	Art.collider(gate, Vector3.UP * 0.72, Vector3(4.95, 1.44, 0.44))
	var tone := Art.material(Data.tint(index), 0.68)
	for j in 9:
		var x := (j - 4) * 0.55
		Art.box(bars, Vector3(x, 0.70, 0), Vector3(0.13, 1.40, 0.18), trim)
	Art.box(bars, Vector3(0, 1.47, 0), Vector3(4.85, 0.17, 0.24), metal)
	Art.box(bars, Vector3(0, 0.36, 0), Vector3(4.85, 0.13, 0.24), metal)
	Art.box(bars, Vector3(0, 0.89, 0), Vector3(0.55, 0.59, 0.27), metal)
	for side in [-1, 1]:
		Art.box(bars, Vector3(0, 0.89, side * 0.147), Vector3(0.16, 0.16, 0.025), tone).rotation.z = PI * 0.25

func _floor(index: int) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = PAVING
	surface.set_shader_parameter("slate", FLAGSTONES)
	surface.set_shader_parameter("tint", Color("#ecedee").lerp(Data.tint(index), 0.10))
	surface.set_shader_parameter("gain", 1.10 if index == Data.ROOMS.size() - 1 else 1.24)
	return surface

func _stone(texture: Texture2D, tint: Color, repeat_size: Vector3, gain: float) -> ShaderMaterial:
	var surface := Art.textured(texture, tint, 0.88)
	surface.set_shader_parameter("repeat_size", repeat_size)
	surface.set_shader_parameter("gain", gain)
	return surface
