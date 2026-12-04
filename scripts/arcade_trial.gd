extends Node3D

const Guest = preload("res://scripts/arcade_enemy.gd")
const Props = preload("res://scripts/arcade_trial_props.gd")
const Art = preload("res://scripts/art.gd")
const HOME_MESSAGES := [
	"Переправа открыта. Билл вернулся к отряду.",
	"Пик-Ман нашёл выход в свой лабиринт.",
	"Альбер пересёк финиш и вернулся на приморское шоссе.",
	"Рюдо кланяется и уходит в своё додзё.",
	"Полосу видно. Блейз возвращается на свой аэродром.",
	"Из трубы машет Марино. Он дома.",
]

var guest_slot: int
var enemy: Guest
var stage := 0
var solved := false
var markers: Array[Node3D] = []
var accent: Material
var standby: Material
var lit: Material
var have_last := false
var last_pos := Vector3.ZERO
var last_warning := ""

func setup(actor: Guest, room_center: Vector3) -> void:
	enemy = actor
	guest_slot = actor.guest_slot
	global_position = room_center
	accent = Art.material(Guest.SIGNALS[guest_slot], 0.72)
	standby = Art.material(Color("#654e53"), 0.10)
	lit = Art.material(Color("#fff2b2"), 0.90)
	_build_arena()
	enemy.attack_swept.connect(on_attack_sweep)

func _build_arena() -> void:
	pass

func _mark(point: Vector2) -> Node3D:
	var marker := Node3D.new()
	marker.position = Vector3(point.x, 0, point.y)
	add_child(marker)
	markers.append(marker)
	return marker

func _distance(index: int, local: Vector3) -> float:
	var offset := markers[index].position - local
	return Vector2(offset.x, offset.z).length()

func _set_label(index: int, caption: String, active: bool) -> void:
	var sign: Label3D = markers[index].get_node("Callsign")
	sign.text = caption
	sign.modulate = Props.CREAM if active else Color("#b3a5a1")
	var lamp := markers[index].get_node_or_null("Pilot") as MeshInstance3D
	if lamp:
		lamp.material_override = lit if active else standby

func _warn(game: Node3D, text: String) -> void:
	if last_warning != text or game.message_time <= 0.0:
		game.notice(text, 2.4)
		last_warning = text

func tick(delta: float, game: Node3D) -> void:
	if solved:
		return
	var local := to_local(game.mage.global_position)
	_tick_arena(delta, game, local)
	last_pos = local
	have_last = true

func _tick_arena(_delta: float, _game: Node3D, _local: Vector3) -> void:
	pass

func on_attack_sweep(_attack: Node3D, _before: float, _after: float, _game: Node3D) -> void:
	pass

func charges_bolt(_caster_position: Vector3) -> bool:
	return false

func on_bolt(_start: Vector3, _end: Vector3, _game: Node3D, _charged := false) -> bool:
	return false

func shot_targets() -> PackedVector3Array:
	return PackedVector3Array()

func on_seal(_at: Vector3, _game: Node3D) -> bool:
	return false

func interact(_game: Node3D) -> bool:
	return false

func prompt(_game: Node3D) -> String:
	return ""

func hint() -> String:
	return ""

func finish_effect(game: Node3D) -> void:
	game.wave(enemy.global_position, 1.5, Guest.SIGNALS[guest_slot], 0.45)
