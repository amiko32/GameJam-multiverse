extends Node3D

const Grunt = preload("res://scripts/arcade_grunt.gd")
const Data = preload("res://scripts/codex_data.gd")
const POSTS := [Vector3(-4.2,0,3.4), Vector3(0.75,0,1.65), Vector3(4.75,0,4.45)]

var guards: Array[Grunt] = []

static func draw_rosters() -> Array[PackedInt32Array]:
	# Rotating the same two offsets gives every cabinet three appearances in a run.
	var visitors: Vector2i = [Vector2i(1,3), Vector2i(2,5), Vector2i(3,4), Vector2i(1,4)].pick_random()
	var total := Data.ROOMS.size()
	var rosters: Array[PackedInt32Array] = []
	for room in total:
		var squad := [room, (room + visitors.x) % total, (room + visitors.y) % total]
		squad.shuffle()
		rosters.append(PackedInt32Array(squad))
	return rosters

func setup(room: int, roster: PackedInt32Array) -> void:
	var center := Data.center(room)
	for i in roster.size():
		var actor := Grunt.new()
		actor.configure(roster[i],center + POSTS[i])
		add_child(actor)
		guards.append(actor)

func tick(delta: float, game: Node3D) -> void:
	for actor in guards:
		if game.mage.health > 0.0:
			actor.tick(delta,game)

func hit(actor: Grunt, amount: float, tag: String, game: Node3D) -> void:
	if not guards.has(actor):
		return
	actor.hurt(amount,tag,game)
	game.audio.play("impact")
	if actor.health > 0.0:
		return
	actor.collision_layer = 0
	actor.hide()
	guards.erase(actor)
	actor.queue_free()
